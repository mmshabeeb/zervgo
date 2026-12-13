import { Body, Controller, Post, Req, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { AuthClaims, JwtAuthGuard } from '../../common/auth.guard';
import { AuthService } from './auth.service';

@ApiTags('Auth')
@Controller()
export class AuthController {
  constructor(private readonly auth: AuthService) {}

  @Post('v1/auth/otp/send')
  sendOtp(@Body() body: { phone: string; app?: 'customer' | 'partner' }) {
    return this.auth.sendOtp(body.phone, body.app ?? 'customer');
  }

  @Post('v1/auth/otp/verify')
  verifyOtp(@Body() body: { phone: string; code: string; app?: 'customer' | 'partner'; device_id?: string }) {
    return this.auth.verifyOtp(body.phone, body.code, body.app ?? 'customer', body.device_id);
  }

  @Post('v1/auth/signup')
  signup(@Body() body: { name: string; phone: string; email?: string; otp_code: string; device_id?: string }) {
    return this.auth.signupCustomer(body.name, body.phone, body.email, body.otp_code, body.device_id);
  }

  @Post('v1/auth/refresh')
  refresh(@Body() body: { refresh_token: string }) {
    return this.auth.refresh(body.refresh_token);
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @Post('v1/auth/logout')
  logout(@Req() req: { user: AuthClaims }) {
    return this.auth.logoutAll(req.user.sub);
  }

  @Post('admin/v1/auth/login')
  adminLogin(@Body() body: { email: string; password: string; totp_code?: string }) {
    return this.auth.adminLogin(body.email, body.password, body.totp_code);
  }
}
