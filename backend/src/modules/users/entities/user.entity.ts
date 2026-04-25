import {
  Column,
  CreateDateColumn,
  Entity,
  Index,
  PrimaryGeneratedColumn,
  UpdateDateColumn,
} from 'typeorm';

export type UserRole = 'parent' | 'provider';

/**
 * PawMigos user.
 *
 * Phase-1 shape: one user, one role (parent OR provider). Single Flutter app
 * per PRD §3 locked decision 1 — the same binary serves both modes, but an
 * individual account is bound to the role they signed up with.
 *
 * Multi-role accounts (a person who is both a parent and a provider) are
 * explicitly deferred; the schema can grow a `secondary_role` column later
 * without a breaking migration.
 */
@Entity({ name: 'users' })
export class User {
  @PrimaryGeneratedColumn('uuid')
  id!: string;

  /**
   * E.164 phone number (e.g. "+919876543210"). Unique.
   * Currently the only authentication surface — PRD §3 locked decision 2.
   */
  @Index({ unique: true })
  @Column({ type: 'varchar', length: 16 })
  phone!: string;

  @Column({ type: 'varchar', length: 16 })
  role!: UserRole;

  @CreateDateColumn({ type: 'timestamptz' })
  createdAt!: Date;

  @UpdateDateColumn({ type: 'timestamptz' })
  updatedAt!: Date;

  @Column({ type: 'timestamptz', nullable: true })
  lastLoginAt!: Date | null;
}
