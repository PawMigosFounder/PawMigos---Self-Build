import { IsIn, IsString, Matches } from 'class-validator';

import { UserRole } from '../../users/entities/user.entity';

export class VerifyOtpRequestDto {
  @IsString()
  @Matches(/^(\+?91)?[6-9]\d{9}$/, {
    message:
      'phone must be a 10-digit Indian mobile number (optionally prefixed with +91)',
  })
  phone!: string;

  @IsString()
  @Matches(/^\d{6}$/, { message: 'code must be exactly 6 digits' })
  code!: string;

  /**
   * Role captured on first login. Ignored for returning users — their
   * existing role is preserved regardless of what the client sends, so a
   * parent can't silently become a provider by passing a different value.
   */
  @IsIn(['parent', 'provider'])
  role!: UserRole;
}

export class AuthUserDto {
  id!: string;
  phone!: string;
  role!: UserRole;
  createdAt!: string;
}

export class VerifyOtpResponseDto {
  accessToken!: string;
  user!: AuthUserDto;
}
