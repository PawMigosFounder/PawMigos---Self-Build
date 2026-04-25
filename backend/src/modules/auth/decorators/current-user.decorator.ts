import { ExecutionContext, createParamDecorator } from '@nestjs/common';

import { User } from '../../users/entities/user.entity';

/**
 * Controller param decorator that returns the authenticated User set on the
 * request by JwtStrategy.validate(). Only meaningful on routes guarded by
 * JwtAuthGuard.
 */
export const CurrentUser = createParamDecorator(
  (_: unknown, ctx: ExecutionContext): User => {
    const req = ctx.switchToHttp().getRequest<{ user: User }>();
    return req.user;
  },
);
