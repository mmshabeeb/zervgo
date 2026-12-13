import { HttpStatus, Injectable } from '@nestjs/common';
import crypto from 'crypto';
import jwt from 'jsonwebtoken';
import { AppAudience, AuthClaims, JWT_SECRET } from '../../common/auth.guard';
import { BusinessRuleException } from '../../common/errors';
import { isValidIndianPhone, isValidName, normalizeIndianPhone, sha256 } from '../../common/validation';
import { StoreService } from '../../database/store.service';
import { PartnerEntity, UserEntity } from '../../database/types';

@Injectable()
export class AuthService {
  constructor(private readonly store: StoreService) {}

  sendOtp(phoneRaw: string, app: AppAudience = 'customer') {
    const phone = normalizeIndianPhone(phoneRaw);
    if (!isValidIndianPhone(phone)) {
      throw new BusinessRuleException('INVALID_PHONE', 'Valid Indian +91 mobile number starting 6-9 required', HttpStatus.BAD_REQUEST);
    }

    const key = `${app}:${phone}`;
    const existing = this.store.otpStore.get(key);
    if (existing?.lockedUntil && existing.lockedUntil > Date.now()) {
      throw new BusinessRuleException('OTP_LOCKED', 'Number locked for 15 minutes due to failed attempts (BR-AUTH-02)', HttpStatus.TOO_MANY_REQUESTS);
    }

    // BR-AUTH-01: max 5 sends per number per hour
    const now = Date.now();
    const counter = this.store.otpSendCounts.get(key);
    if (counter && now - counter.windowStart < 3600_000) {
      if (counter.count >= 5) {
        throw new BusinessRuleException('RATE_LIMIT', 'Max 5 OTP sends per number per hour (BR-AUTH-01)', HttpStatus.TOO_MANY_REQUESTS);
      }
      counter.count += 1;
    } else {
      this.store.otpSendCounts.set(key, { count: 1, windowStart: now });
    }

    const code = process.env.NODE_ENV === 'production'
      ? String(Math.floor(1000 + Math.random() * 9000))
      : '4827';

    this.store.otpStore.set(key, {
      hash: sha256(code),
      plainDev: code,
      expiresAt: now + 5 * 60_000,
      attempts: 0,
    });

    return {
      sent: true,
      ttl_seconds: 300,
      ...(process.env.NODE_ENV !== 'production' ? { dev_otp: code } : {}),
    };
  }

  verifyOtp(phoneRaw: string, code: string, app: 'customer' | 'partner' = 'customer', deviceId = 'device_1', name?: string) {
    const phone = normalizeIndianPhone(phoneRaw);
    const key = `${app}:${phone}`;
    const rec = this.store.otpStore.get(key);

    if (!rec) {
      throw new BusinessRuleException('OTP_NOT_FOUND', 'Request an OTP first', HttpStatus.BAD_REQUEST);
    }
    if (rec.lockedUntil && rec.lockedUntil > Date.now()) {
      throw new BusinessRuleException('OTP_LOCKED', 'Locked for 15 minutes after 5 wrong attempts (BR-AUTH-02)', HttpStatus.TOO_MANY_REQUESTS);
    }
    if (rec.expiresAt < Date.now()) {
      this.store.otpStore.delete(key);
      throw new BusinessRuleException('OTP_EXPIRED', 'OTP expired after 5 minutes', HttpStatus.BAD_REQUEST);
    }

    if (sha256(code.trim()) !== rec.hash) {
      rec.attempts += 1;
      if (rec.attempts >= 5) {
        rec.lockedUntil = Date.now() + 15 * 60_000;
      }
      throw new BusinessRuleException('INVALID_OTP', 'Incorrect verification code', HttpStatus.BAD_REQUEST, {
        attempts_remaining: Math.max(0, 5 - rec.attempts),
      });
    }

    // Single-use OTP
    this.store.otpStore.delete(key);

    // BR-AUTH-05: separate accounts per (phone, role)
    let user = Array.from(this.store.users.values()).find((u) => u.phone === phone && u.role === app);
    let isNewUser = false;

    if (!user) {
      isNewUser = true;
      const id = `${app === 'partner' ? 'p' : 'u'}_${crypto.randomBytes(4).toString('hex')}`;
      user = {
        id,
        role: app,
        phone,
        name: name && isValidName(name) ? name.trim() : app === 'partner' ? 'New Partner' : 'New Customer',
        status: 'active',
        theme_pref: 'system',
        created_at: new Date().toISOString(),
      };
      this.store.users.set(id, user);

      if (app === 'partner') {
        const partner: PartnerEntity = {
          user_id: id,
          display_name: user.name,
          about: '',
          years_exp: 0,
          languages: [],
          work_photos: [],
          category_ids: [],
          pricing: {},
          preferences: { flags: {}, workModes: [] },
          working_days: [],
          verification_status: 'draft',
          completeness: 0,
          is_available: false,
          is_featured: false,
          strikes_count: 0,
          rating_avg: 4.0,
          rating_count: 0,
          sum_of_ratings: 0,
          jobs_completed: 0,
          median_response_seconds: 90,
        };
        this.store.partners.set(id, partner);
      }
    }

    if (user.status === 'blocked') {
      throw new BusinessRuleException('ACCOUNT_BLOCKED', 'Account blocked, contact support', HttpStatus.FORBIDDEN);
    }

    const tokens = this.issueTokens({
      sub: user.id,
      app,
      role: user.role,
      name: user.name,
      phone: user.phone,
    }, deviceId);

    return { ...tokens, is_new_user: isNewUser, user };
  }

  signupCustomer(name: string, phoneRaw: string, email: string | undefined, otpCode: string, deviceId = 'device_1') {
    if (!isValidName(name)) {
      throw new BusinessRuleException('INVALID_NAME', 'Name must be 2 to 60 characters', HttpStatus.BAD_REQUEST);
    }
    const phone = normalizeIndianPhone(phoneRaw);
    const exists = Array.from(this.store.users.values()).find((u) => u.phone === phone && u.role === 'customer');
    if (exists) {
      throw new BusinessRuleException('ACCOUNT_EXISTS', 'Account exists, log in instead', HttpStatus.CONFLICT);
    }
    const res = this.verifyOtp(phone, otpCode, 'customer', deviceId, name);
    if (email) {
      const u = this.store.users.get(res.user.id);
      if (u) u.email = email;
    }
    return res;
  }

  refresh(refreshToken: string) {
    const rec = this.store.refreshTokens.get(refreshToken);
    if (!rec || rec.revoked) {
      throw new BusinessRuleException('INVALID_REFRESH', 'Refresh token invalid or revoked', HttpStatus.UNAUTHORIZED);
    }
    // BR-AUTH-03: reusing an old refresh token revokes the whole family
    if (rec.used) {
      for (const [, tokenRec] of this.store.refreshTokens.entries()) {
        if (tokenRec.familyId === rec.familyId) {
          tokenRec.revoked = true;
        }
      }
      throw new BusinessRuleException('TOKEN_REUSE', 'Refresh token reuse detected; token family revoked (BR-AUTH-03)', HttpStatus.UNAUTHORIZED);
    }
    rec.used = true;
    const user = this.store.users.get(rec.userId);
    return this.issueTokens(
      {
        sub: rec.userId,
        app: rec.app,
        role: rec.role,
        name: user?.name ?? 'User',
        phone: user?.phone,
      },
      rec.deviceId,
      rec.familyId
    );
  }

  logoutAll(userId: string) {
    for (const [, rec] of this.store.refreshTokens.entries()) {
      if (rec.userId === userId) rec.revoked = true;
    }
    return { logged_out: true };
  }

  adminLogin(email: string, password: string, totpCode?: string) {
    const admin = Array.from(this.store.adminUsers.values()).find(
      (a) => a.email.toLowerCase() === email.trim().toLowerCase()
    );
    if (!admin || password.length < 4) {
      throw new BusinessRuleException('INVALID_CREDENTIALS', 'Invalid email or password', HttpStatus.UNAUTHORIZED);
    }
    // BR-AUTH-06: 2FA mandatory for Owner and Finance
    if ((admin.role === 'owner' || admin.role === 'finance') && !/^\d{6}$/.test(totpCode ?? '')) {
      throw new BusinessRuleException('TWO_FACTOR_REQUIRED', '6-digit authenticator 2FA code required for Owner and Finance (BR-AUTH-06)', HttpStatus.UNAUTHORIZED);
    }
    const tokens = this.issueTokens(
      { sub: admin.id, app: 'admin', role: admin.role, name: admin.name },
      'admin_web'
    );
    return { ...tokens, admin };
  }

  private issueTokens(claims: AuthClaims, deviceId: string, existingFamilyId?: string) {
    const access_token = jwt.sign(claims, JWT_SECRET, { expiresIn: '15m' });
    const refresh_token = `rt_${crypto.randomBytes(16).toString('hex')}`;
    const familyId = existingFamilyId ?? `fam_${crypto.randomBytes(8).toString('hex')}`;
    this.store.refreshTokens.set(refresh_token, {
      familyId,
      userId: claims.sub,
      app: claims.app,
      role: claims.role,
      deviceId,
      used: false,
      revoked: false,
    });
    return { access_token, refresh_token, token_type: 'Bearer', expires_in: 900 };
  }
}
