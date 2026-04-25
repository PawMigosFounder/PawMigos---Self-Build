import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';

import { User, UserRole } from './entities/user.entity';

@Injectable()
export class UsersService {
  constructor(
    @InjectRepository(User)
    private readonly users: Repository<User>,
  ) {}

  findById(id: string): Promise<User | null> {
    return this.users.findOne({ where: { id } });
  }

  findByPhone(phone: string): Promise<User | null> {
    return this.users.findOne({ where: { phone } });
  }

  /**
   * Find an existing user by phone or create one with `role`. Role is
   * captured on first successful OTP verify and never changed implicitly.
   */
  async upsertOnLogin(phone: string, role: UserRole): Promise<User> {
    const existing = await this.findByPhone(phone);
    if (existing) {
      existing.lastLoginAt = new Date();
      return this.users.save(existing);
    }
    const created = this.users.create({
      phone,
      role,
      lastLoginAt: new Date(),
    });
    return this.users.save(created);
  }
}
