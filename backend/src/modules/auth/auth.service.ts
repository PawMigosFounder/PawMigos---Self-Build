import {
  Injectable,
  Logger,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import { InjectRepository } from '@nestjs/typeorm';
import * as bcrypt from 'bcrypt';
import { LessThan, Repository } from 'typeorm';

import { User, UserRole } from '../users/entities/user.entity';
import { UsersService } from '../users/users.service';
import { AuthUserDto } from './dto/verify-otp.dto';
import { OtpAttempt } from './entities/otp-attempt.entity';

const OTP_TTL_SEC = 5 * 60; // 5 min
const MAX_VERIFY_ATTEMPTS = 5;
const BCRYPT_ROUNDS = 10;

/**
 * JWT payload kept intentionally PII-free.
 *
 * `sub` is the user UUID — the only identifier the strategy needs to
 * re-fetch the full user record on every request. Phone numbers (PII per
 * PRD §18) are NOT embedded in the token because JWTs are signed but not
 * encrypted; anything in the payload is readable by anyone who captures
 * the token. The `role` claim is included so route guards can authorize
 * without a DB hit when the strategy hasn't yet hydrated the user.
 *
 * Sprint-1A security review (P0): removed `phone` from the payload.
 */
export interface JwtPayload {
  sub: string;
  role: UserRole;
}

export interface IssueTokenResult {
  accessToken: string;
  user: AuthUserDto;
}

@Injectable()
export class AuthService {
  private readonly logger = new Logger(AuthService.name);

  constructor(
    @InjectRepository(OtpAttempt)
    private readonly otpRepo: Repository<OtpAttempt>,
    private readonly users: UsersService,
    private readonly jwt: JwtService,
    private readonly config: ConfigService,
  ) {}

  /**
   * Normalize a user-supplied phone to E.164 (+91…). Validation at the DTO
   * layer already confirms the shape; this is purely canonicalization so
   * the DB stores one representation.
   */
  normalizePhone(raw: string): string {
    const digits = raw.replace(/[^0-9]/g, '');
    const local = digits.length === 12 && digits.startsWith('91')
      ? digits.slice(2)
      : digits;
    return `+91${local}`;
  }

  /**
   * Generate and store a new OTP for `phone`. In dev we also surface the
   * raw code on the response — see SendOtpResponseDto.devOtp.
   */
  async sendOtp(rawPhone: string): Promise<{
    sent: boolean;
    expiresInSec: number;
    devOtp?: string;
  }> {
    const phone = this.normalizePhone(rawPhone);
    const code = this.generateCode();
    const codeHash = await bcrypt.hash(code, BCRYPT_ROUNDS);
    const expiresAt = new Date(Date.now() + OTP_TTL_SEC * 1000);

    const attempt = this.otpRepo.create({
      phone,
      codeHash,
      expiresAt,
      attemptCount: 0,
      consumedAt: null,
    });
    await this.otpRepo.save(attempt);

    const isProd =
      this.config.get<string>('NODE_ENV', 'development') === 'production';

    // Always log the code in dev so a tester can read it from the server
    // console even if the client response is lost.
    if (!isProd) {
      this.logger.log(`[mock-otp] phone=${phone} code=${code}`);
    }

    return {
      sent: true,
      expiresInSec: OTP_TTL_SEC,
      devOtp: isProd ? undefined : code,
    };
  }

  /**
   * Verify the submitted code. On success returns a signed JWT and the user
   * profile. Side-effect: marks the OTP as consumed and upserts the user.
   *
   * For returning users, the `role` in the request is ignored and the
   * stored role wins — prevents role-switching via a crafted verify call.
   */
  async verifyOtp(
    rawPhone: string,
    code: string,
    requestedRole: UserRole,
  ): Promise<IssueTokenResult> {
    const phone = this.normalizePhone(rawPhone);
    const attempt = await this.otpRepo.findOne({
      where: { phone, consumedAt: null },
      order: { createdAt: 'DESC' },
    });

    if (!attempt) {
      throw new UnauthorizedException({
        error: {
          code: 'NO_ACTIVE_OTP',
          message: 'Request a new OTP.',
        },
      });
    }

    if (attempt.expiresAt.getTime() < Date.now()) {
      throw new UnauthorizedException({
        error: { code: 'EXPIRED_OTP', message: 'OTP has expired.' },
      });
    }

    if (attempt.attemptCount >= MAX_VERIFY_ATTEMPTS) {
      throw new UnauthorizedException({
        error: {
          code: 'TOO_MANY_ATTEMPTS',
          message: 'Too many attempts. Request a new OTP.',
        },
      });
    }

    // Always bump attemptCount BEFORE the bcrypt compare so that a timing
    // attack or flurry of bad guesses can't exceed the cap.
    attempt.attemptCount += 1;
    await this.otpRepo.save(attempt);

    const ok = await bcrypt.compare(code, attempt.codeHash);
    if (!ok) {
      throw new UnauthorizedException({
        error: { code: 'INVALID_OTP', message: 'Incorrect OTP.' },
      });
    }

    attempt.consumedAt = new Date();
    await this.otpRepo.save(attempt);

    const user = await this.users.upsertOnLogin(phone, requestedRole);

    return this.issueTokenFor(user);
  }

  issueTokenFor(user: User): IssueTokenResult {
    const payload: JwtPayload = {
      sub: user.id,
      role: user.role,
    };
    const accessToken = this.jwt.sign(payload);
    return {
      accessToken,
      user: {
        id: user.id,
        phone: user.phone,
        role: user.role,
        createdAt: user.createdAt.toISOString(),
      },
    };
  }

  /**
   * Sprint-1A logout is a client-side token drop. Server-side invalidation
   * (refresh-token revocation + access-token blacklist) lands in Sprint-1B
   * when refresh tokens are introduced. Until then this is a no-op but we
   * still expose the endpoint so the client contract is stable.
   */
  async logout(user: User): Promise<void> {
    this.logger.log(`logout userId=${user.id}`);
  }

  /**
   * House-keeping helper. Not scheduled yet — Sprint-1B adds a cron or
   * pg_cron job to purge expired+consumed OTPs nightly.
   */
  purgeExpired(before = new Date()): Promise<{ affected?: number | null }> {
    return this.otpRepo.delete({ expiresAt: LessThan(before) });
  }

  private generateCode(): string {
    // 6 random digits, zero-padded.
    const n = Math.floor(Math.random() * 1_000_000);
    return n.toString().padStart(6, '0');
  }
}
