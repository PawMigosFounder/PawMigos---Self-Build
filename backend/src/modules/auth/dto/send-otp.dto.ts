import { IsString, Matches } from 'class-validator';

/**
 * 10-digit Indian mobile number with or without the +91 prefix. Normalization
 * happens server-side in AuthService.normalizePhone().
 */
export class SendOtpRequestDto {
  @IsString()
  @Matches(/^(\+?91)?[6-9]\d{9}$/, {
    message:
      'phone must be a 10-digit Indian mobile number (optionally prefixed with +91)',
  })
  phone!: string;
}

export class SendOtpResponseDto {
  /** Always true when the mock OTP is "delivered". */
  sent!: boolean;

  /** Time-to-live of the OTP in seconds. */
  expiresInSec!: number;

  /**
   * Dev-only convenience: the raw 6-digit code is returned so the Flutter
   * client can prefill the OTP field during manual testing. NEVER present
   * in production responses — guard is `NODE_ENV !== 'production'`.
   */
  devOtp?: string;
}
