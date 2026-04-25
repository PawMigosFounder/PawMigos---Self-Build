import {
  Column,
  CreateDateColumn,
  Entity,
  Index,
  PrimaryGeneratedColumn,
} from 'typeorm';

/**
 * A single OTP that was issued to a phone number.
 *
 * Design notes:
 * - The raw 6-digit code is never stored. `codeHash` is a bcrypt hash, so an
 *   attacker with DB read access cannot brute-force past OTPs offline.
 * - Each verify attempt increments `attemptCount` on the latest unconsumed
 *   row. When `attemptCount` hits 5 (or `expiresAt` has passed) the row is
 *   effectively dead and the user must request a new OTP.
 * - On successful verify, `consumedAt` is stamped and the row is never
 *   re-used. Replay protection.
 * - Sprint-1A has no rate limiting on send-otp. Sprint-1B adds a per-phone
 *   and per-IP rate limit; the schema has `attemptCount` + created/expires
 *   timestamps so the guard can read a sliding window from here.
 */
@Entity({ name: 'otp_attempts' })
@Index(['phone', 'createdAt'])
export class OtpAttempt {
  @PrimaryGeneratedColumn('uuid')
  id!: string;

  @Column({ type: 'varchar', length: 16 })
  phone!: string;

  /** bcrypt hash of the 6-digit code. */
  @Column({ type: 'varchar', length: 128 })
  codeHash!: string;

  @Column({ type: 'timestamptz' })
  expiresAt!: Date;

  @Column({ type: 'int', default: 0 })
  attemptCount!: number;

  @Column({ type: 'timestamptz', nullable: true })
  consumedAt!: Date | null;

  @CreateDateColumn({ type: 'timestamptz' })
  createdAt!: Date;
}
