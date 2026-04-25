import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Post,
  UseGuards,
} from '@nestjs/common';

import { User } from '../users/entities/user.entity';
import { CurrentUser } from './decorators/current-user.decorator';
import {
  SendOtpRequestDto,
  SendOtpResponseDto,
} from './dto/send-otp.dto';
import {
  AuthUserDto,
  VerifyOtpRequestDto,
  VerifyOtpResponseDto,
} from './dto/verify-otp.dto';
import { AuthService } from './auth.service';
import { JwtAuthGuard } from './guards/jwt-auth.guard';

@Controller('auth')
export class AuthController {
  constructor(private readonly auth: AuthService) {}

  @Post('send-otp')
  @HttpCode(HttpStatus.OK)
  async sendOtp(
    @Body() body: SendOtpRequestDto,
  ): Promise<SendOtpResponseDto> {
    return this.auth.sendOtp(body.phone);
  }

  @Post('verify-otp')
  @HttpCode(HttpStatus.OK)
  async verifyOtp(
    @Body() body: VerifyOtpRequestDto,
  ): Promise<VerifyOtpResponseDto> {
    const { accessToken, user } = await this.auth.verifyOtp(
      body.phone,
      body.code,
      body.role,
    );
    return { accessToken, user };
  }

  @Get('me')
  @UseGuards(JwtAuthGuard)
  me(@CurrentUser() user: User): { user: AuthUserDto } {
    return {
      user: {
        id: user.id,
        phone: user.phone,
        role: user.role,
        createdAt: user.createdAt.toISOString(),
      },
    };
  }

  @Post('logout')
  @HttpCode(HttpStatus.OK)
  @UseGuards(JwtAuthGuard)
  async logout(
    @CurrentUser() user: User,
  ): Promise<{ loggedOut: true }> {
    await this.auth.logout(user);
    return { loggedOut: true };
  }
}
