import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import { Test, TestingModule } from '@nestjs/testing';
import { getRepositoryToken } from '@nestjs/typeorm';
import * as bcrypt from 'bcrypt';
import { Repository } from 'typeorm';

import { User } from '../users/entities/user.entity';
import { UsersService } from '../users/users.service';
import { AuthService } from './auth.service';
import { OtpAttempt } from './entities/otp-attempt.entity';

describe('AuthService', () => {
  let service: AuthService;
  let otpRepo: jest.Mocked<Repository<OtpAttempt>>;
  let users: jest.Mocked<UsersService>;
  let jwt: jest.Mocked<JwtService>;
  let config: jest.Mocked<ConfigService>;

  beforeEach(async () => {
    otpRepo = {
      create: jest.fn((v) => v as unknown as OtpAttempt),
      save: jest.fn(async (v) => v as OtpAttempt),
      findOne: jest.fn(),
      delete: jest.fn(),
    } as unknown as jest.Mocked<Repository<OtpAttempt>>;

    users = {
      upsertOnLogin: jest.fn(),
      findById: jest.fn(),
      findByPhone: jest.fn(),
    } as unknown as jest.Mocked<UsersService>;

    jwt = { sign: jest.fn(() => 'signed.jwt.token') } as unknown as jest.Mocked<JwtService>;

    config = {
      get: jest.fn((k: string, fallback?: string) => {
        if (k === 'NODE_ENV') return 'development';
        return fallback;
      }),
    } as unknown as jest.Mocked<ConfigService>;

    const mod: TestingModule = await Test.createTestingModule({
      providers: [
        AuthService,
        { provide: getRepositoryToken(OtpAttempt), useValue: otpRepo },
        { provide: UsersService, useValue: users },
        { provide: JwtService, useValue: jwt },
        { provide: ConfigService, useValue: config },
      ],
    }).compile();

    service = mod.get(AuthService);
  });

  describe('normalizePhone', () => {
    it.each([
      ['9876543210', '+919876543210'],
      ['+919876543210', '+919876543210'],
      ['919876543210', '+919876543210'],
      ['98765-43210', '+919876543210'],
    ])('normalizes %s to %s', (input, expected) => {
      expect(service.normalizePhone(input)).toBe(expected);
    });
  });

  describe('sendOtp', () => {
    it('persists a hashed code, returns ttl, and surfaces devOtp in dev', async () => {
      const result = await service.sendOtp('9876543210');

      expect(result.sent).toBe(true);
      expect(result.expiresInSec).toBe(300);
      expect(result.devOtp).toMatch(/^\d{6}$/);

      expect(otpRepo.save).toHaveBeenCalledTimes(1);
      const saved = otpRepo.save.mock.calls[0][0] as OtpAttempt;
      expect(saved.phone).toBe('+919876543210');
      expect(saved.codeHash).not.toBe(result.devOtp);
      expect(await bcrypt.compare(result.devOtp!, saved.codeHash)).toBe(true);
    });

    it('omits devOtp in production', async () => {
      config.get.mockImplementation((k: string, fallback?: string) =>
        k === 'NODE_ENV' ? 'production' : fallback,
      );
      const result = await service.sendOtp('9876543210');
      expect(result.devOtp).toBeUndefined();
    });
  });

  describe('verifyOtp', () => {
    const phone = '+919876543210';
    const code = '123456';

    async function activeAttempt(
      overrides: Partial<OtpAttempt> = {},
    ): Promise<OtpAttempt> {
      return {
        id: 'otp-1',
        phone,
        codeHash: await bcrypt.hash(code, 4),
        expiresAt: new Date(Date.now() + 60_000),
        attemptCount: 0,
        consumedAt: null,
        createdAt: new Date(),
        ...overrides,
      } as OtpAttempt;
    }

    it('rejects when no active OTP exists', async () => {
      otpRepo.findOne.mockResolvedValue(null);
      await expect(
        service.verifyOtp('9876543210', code, 'parent'),
      ).rejects.toMatchObject({ response: { error: { code: 'NO_ACTIVE_OTP' } } });
    });

    it('rejects an expired OTP', async () => {
      otpRepo.findOne.mockResolvedValue(
        await activeAttempt({ expiresAt: new Date(Date.now() - 1) }),
      );
      await expect(
        service.verifyOtp('9876543210', code, 'parent'),
      ).rejects.toMatchObject({ response: { error: { code: 'EXPIRED_OTP' } } });
    });

    it('rejects once max attempts is hit', async () => {
      otpRepo.findOne.mockResolvedValue(
        await activeAttempt({ attemptCount: 5 }),
      );
      await expect(
        service.verifyOtp('9876543210', code, 'parent'),
      ).rejects.toMatchObject({
        response: { error: { code: 'TOO_MANY_ATTEMPTS' } },
      });
    });

    it('bumps attemptCount on a wrong code and throws INVALID_OTP', async () => {
      const row = await activeAttempt();
      otpRepo.findOne.mockResolvedValue(row);
      await expect(
        service.verifyOtp('9876543210', '000000', 'parent'),
      ).rejects.toMatchObject({ response: { error: { code: 'INVALID_OTP' } } });
      expect(row.attemptCount).toBe(1);
    });

    it('consumes the OTP, upserts the user, and issues a token on success', async () => {
      const row = await activeAttempt();
      otpRepo.findOne.mockResolvedValue(row);
      const storedUser: User = {
        id: 'u-1',
        phone,
        role: 'parent',
        createdAt: new Date('2026-04-24T00:00:00.000Z'),
        updatedAt: new Date(),
        lastLoginAt: new Date(),
      };
      users.upsertOnLogin.mockResolvedValue(storedUser);

      const result = await service.verifyOtp('9876543210', code, 'parent');

      expect(row.consumedAt).not.toBeNull();
      expect(users.upsertOnLogin).toHaveBeenCalledWith(phone, 'parent');
      expect(result.accessToken).toBe('signed.jwt.token');
      expect(result.user).toEqual({
        id: 'u-1',
        phone,
        role: 'parent',
        createdAt: '2026-04-24T00:00:00.000Z',
      });

      // Sprint-1A security review (P0): JWT payload must NOT include phone
      // (PII per PRD §18). Lock that contract here so a future regression
      // surfaces in CI rather than in a token capture.
      expect(jwt.sign).toHaveBeenCalledTimes(1);
      const signedPayload = jwt.sign.mock.calls[0][0] as Record<string, unknown>;
      expect(signedPayload).toEqual({ sub: 'u-1', role: 'parent' });
      expect(signedPayload).not.toHaveProperty('phone');
    });

    it('preserves the stored role when a returning user passes a different one', async () => {
      const row = await activeAttempt();
      otpRepo.findOne.mockResolvedValue(row);
      const storedUser: User = {
        id: 'u-1',
        phone,
        role: 'provider', // stored as provider
        createdAt: new Date('2026-04-24T00:00:00.000Z'),
        updatedAt: new Date(),
        lastLoginAt: new Date(),
      };
      users.upsertOnLogin.mockImplementation(async () => storedUser);

      // Client sends "parent" but the stored user is a provider — the
      // UsersService is responsible for preserving the existing role.
      const result = await service.verifyOtp('9876543210', code, 'parent');

      expect(result.user.role).toBe('provider');
    });
  });
});
