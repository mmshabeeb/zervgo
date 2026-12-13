import {
  CanActivate,
  ExecutionContext,
  HttpStatus,
  Injectable,
  SetMetadata,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import jwt from 'jsonwebtoken';
import { BusinessRuleException } from './errors';

export type AppAudience = 'customer' | 'partner' | 'admin';
export type AdminRole = 'owner' | 'admin' | 'support' | 'finance';

export interface AuthClaims {
  sub: string;
  app: AppAudience;
  role: string; // 'customer' | 'partner' | AdminRole
  name: string;
  phone?: string;
}

export const JWT_SECRET = process.env.JWT_SECRET ?? 'zervgo-dev-secret-change-in-prod';

export const APP_KEY = 'zervgo_app';
export const ROLES_KEY = 'zervgo_roles';

export const RequireApp = (app: AppAudience) => SetMetadata(APP_KEY, app);
export const RequireAdminRoles = (...roles: AdminRole[]) => SetMetadata(ROLES_KEY, roles);

@Injectable()
export class JwtAuthGuard implements CanActivate {
  constructor(private readonly reflector: Reflector) {}

  canActivate(context: ExecutionContext): boolean {
    const req = context.switchToHttp().getRequest();
    const header = req.headers['authorization'] as string | undefined;
    if (!header || !header.startsWith('Bearer ')) {
      throw new BusinessRuleException('UNAUTHORIZED', 'Missing Bearer token', HttpStatus.UNAUTHORIZED);
    }

    const token = header.slice(7);
    let claims: AuthClaims;
    try {
      claims = jwt.verify(token, JWT_SECRET) as AuthClaims;
    } catch {
      throw new BusinessRuleException('INVALID_TOKEN', 'Access token invalid or expired', HttpStatus.UNAUTHORIZED);
    }

    // BR-AUTH-05 App separation
    const requiredApp = this.reflector.getAllAndOverride<AppAudience | undefined>(APP_KEY, [
      context.getHandler(),
      context.getClass(),
    ]);
    if (requiredApp && claims.app !== requiredApp) {
      throw new BusinessRuleException(
        'APP_MISMATCH',
        `Token app "${claims.app}" cannot access ${requiredApp} endpoints (BR-AUTH-05)`,
        HttpStatus.FORBIDDEN
      );
    }

    const requiredRoles = this.reflector.getAllAndOverride<AdminRole[] | undefined>(ROLES_KEY, [
      context.getHandler(),
      context.getClass(),
    ]);
    if (requiredRoles && requiredRoles.length > 0 && !requiredRoles.includes(claims.role as AdminRole)) {
      throw new BusinessRuleException(
        'FORBIDDEN',
        `Role "${claims.role}" lacks permission for this endpoint`,
        HttpStatus.FORBIDDEN
      );
    }

    req.user = claims;
    return true;
  }
}
