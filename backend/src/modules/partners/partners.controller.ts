import { Body, Controller, Get, HttpStatus, Param, Post, Put, Req, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { AuthClaims, JwtAuthGuard, RequireApp } from '../../common/auth.guard';
import { BusinessRuleException } from '../../common/errors';
import { isValidAadhaar } from '../../common/validation';
import { StoreService } from '../../database/store.service';
import { PartnerEntity } from '../../database/types';

@ApiTags('Partner Onboarding & Profile')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@RequireApp('partner')
@Controller('v1')
export class PartnersController {
  constructor(private readonly store: StoreService) {}

  private getPartner(userId: string): PartnerEntity {
    const p = this.store.partners.get(userId);
    if (!p) throw new BusinessRuleException('NOT_FOUND', 'Partner profile not found', HttpStatus.NOT_FOUND);
    return p;
  }

  @Get('partner/me')
  getMe(@Req() req: { user: AuthClaims }) {
    const partner = this.getPartner(req.user.sub);
    const completeness = this.store.computePartnerCompleteness(partner);
    return { partner, completeness };
  }

  @Get('partner/me/completeness')
  getCompleteness(@Req() req: { user: AuthClaims }) {
    const partner = this.getPartner(req.user.sub);
    return this.store.computePartnerCompleteness(partner);
  }

  @Put('partner/me/categories')
  saveCategories(@Req() req: { user: AuthClaims }, @Body() body: { category_ids: string[] }) {
    if (!Array.isArray(body.category_ids) || body.category_ids.length < 1 || body.category_ids.length > 5) {
      throw new BusinessRuleException('INVALID_CATEGORIES', 'Select 1 to 5 categories', HttpStatus.BAD_REQUEST);
    }
    const partner = this.getPartner(req.user.sub);
    partner.category_ids = body.category_ids;
    return this.store.computePartnerCompleteness(partner);
  }

  @Put('partner/me/profile')
  saveProfile(
    @Req() req: { user: AuthClaims },
    @Body() body: { display_name: string; years_exp: number; about: string; languages: string[]; work_photos?: string[] }
  ) {
    if (body.about.trim().length < 30 || body.about.trim().length > 400) {
      throw new BusinessRuleException('INVALID_ABOUT', 'About must be 30 to 400 characters', HttpStatus.BAD_REQUEST);
    }
    if (body.years_exp < 0 || body.years_exp > 50) {
      throw new BusinessRuleException('INVALID_EXPERIENCE', 'Experience must be 0 to 50 years', HttpStatus.BAD_REQUEST);
    }
    const partner = this.getPartner(req.user.sub);
    partner.display_name = body.display_name.trim();
    partner.years_exp = body.years_exp;
    partner.about = body.about.trim();
    partner.languages = body.languages;
    if (body.work_photos) partner.work_photos = body.work_photos;
    return this.store.computePartnerCompleteness(partner);
  }

  @Put('partner/me/service-area')
  saveServiceArea(
    @Req() req: { user: AuthClaims },
    @Body() body: { lat: number; lng: number; address: string; city: string; radius_km: number }
  ) {
    if (body.radius_km < 1 || body.radius_km > this.store.serviceRules.max_travel_radius_km) {
      throw new BusinessRuleException('INVALID_RADIUS', `Radius must be 1 to ${this.store.serviceRules.max_travel_radius_km} km`, HttpStatus.BAD_REQUEST);
    }
    const partner = this.getPartner(req.user.sub);
    partner.service_area = body;
    return this.store.computePartnerCompleteness(partner);
  }

  @Put('partner/me/pricing')
  savePricing(
    @Req() req: { user: AuthClaims },
    @Body() body: { category_id: string; hourly: number; halfDay: number; daily: number; weekly: number; contractTypes: string[]; perSqftRate?: number }
  ) {
    if (body.hourly <= 0 || body.halfDay <= 0 || body.daily <= 0 || body.weekly <= 0) {
      throw new BusinessRuleException('INVALID_RATES', 'Rates must be positive integers in paise', HttpStatus.BAD_REQUEST);
    }
    const partner = this.getPartner(req.user.sub);
    partner.pricing[body.category_id] = {
      hourly: body.hourly,
      halfDay: body.halfDay,
      daily: body.daily,
      weekly: body.weekly,
      contractTypes: body.contractTypes,
      perSqftRate: body.perSqftRate ?? 0,
    };
    return this.store.computePartnerCompleteness(partner);
  }

  @Put('partner/me/preferences')
  savePreferences(
    @Req() req: { user: AuthClaims },
    @Body() body: { flags: Record<string, boolean>; work_modes: string[] }
  ) {
    if (!body.work_modes || body.work_modes.length === 0) {
      throw new BusinessRuleException('INVALID_WORK_MODES', 'At least 1 work mode is required', HttpStatus.BAD_REQUEST);
    }
    const partner = this.getPartner(req.user.sub);
    partner.preferences = { flags: body.flags ?? {}, workModes: body.work_modes };
    return this.store.computePartnerCompleteness(partner);
  }

  @Put('partner/me/availability')
  saveAvailability(
    @Req() req: { user: AuthClaims },
    @Body() body: { working_days: string[]; is_available?: boolean }
  ) {
    if (!body.working_days || body.working_days.length === 0) {
      throw new BusinessRuleException('INVALID_WORKING_DAYS', 'At least 1 working day is required', HttpStatus.BAD_REQUEST);
    }
    const partner = this.getPartner(req.user.sub);
    partner.working_days = body.working_days;
    if (body.is_available !== undefined) {
      const comp = this.store.computePartnerCompleteness(partner);
      if (body.is_available && !comp.can_go_online) {
        throw new BusinessRuleException('CANNOT_GO_ONLINE', 'Completeness must be 100% and verification approved (BR-ONB-02)', HttpStatus.UNPROCESSABLE_ENTITY);
      }
      partner.is_available = body.is_available;
    }
    return this.store.computePartnerCompleteness(partner);
  }

  @Post('partner/me/kyc')
  submitKyc(
    @Req() req: { user: AuthClaims },
    @Body() body: { front_key: string; back_key: string; number: string; consent: boolean }
  ) {
    if (!isValidAadhaar(body.number)) {
      throw new BusinessRuleException('INVALID_AADHAAR', 'Aadhaar checksum invalid', HttpStatus.BAD_REQUEST);
    }
    if (!body.front_key || !body.back_key || !body.consent) {
      throw new BusinessRuleException('KYC_INCOMPLETE', 'Front, back images and consent are required', HttpStatus.BAD_REQUEST);
    }
    const partner = this.getPartner(req.user.sub);
    const digits = body.number.replace(/\s+/g, '');
    // BR-ONB-03: editing KYC after approval sets status to in_review and takes partner offline
    partner.kyc = {
      front_key: body.front_key,
      back_key: body.back_key,
      number_last4: digits.slice(-4),
      consent: true,
      background_check: 'clear',
    };
    partner.verification_status = 'in_review';
    partner.is_available = false;
    return this.store.computePartnerCompleteness(partner);
  }

  @Post('partner/me/online')
  toggleOnline(@Req() req: { user: AuthClaims }, @Body() body: { is_available: boolean }) {
    const partner = this.getPartner(req.user.sub);
    const comp = this.store.computePartnerCompleteness(partner);
    if (body.is_available && !comp.can_go_online) {
      throw new BusinessRuleException(
        'ONBOARDING_GATE',
        'Partner can go online only if completeness = 100 and verification_status = approved (BR-ONB-02)',
        HttpStatus.UNPROCESSABLE_ENTITY
      );
    }
    const hasActiveJob = Array.from(this.store.orders.values()).some(
      (o) => o.partner_id === partner.user_id && o.status === 'in_progress'
    );
    if (!body.is_available && hasActiveJob) {
      throw new BusinessRuleException('JOB_IN_PROGRESS', 'Cannot go offline while a job is in progress', HttpStatus.CONFLICT);
    }
    partner.is_available = body.is_available;
    return { is_available: partner.is_available };
  }

  @Post('uploads/sign')
  signUpload(@Body() body: { filename: string; content_type: string }) {
    return {
      key: `uploads/${Date.now()}_${body.filename}`,
      upload_url: `https://storage.zervgo.local/signed/${encodeURIComponent(body.filename)}`,
      expires_in: 300,
    };
  }

  @Get('partner/earnings')
  getEarnings(@Req() req: { user: AuthClaims }) {
    const orders = Array.from(this.store.orders.values()).filter(
      (o) => o.partner_id === req.user.sub && (o.status === 'completed' || o.status === 'invoiced')
    );
    const total = orders.reduce((acc, o) => acc + o.price.subtotal, 0);
    return { total_earned_paise: total, commission_percent: 0, orders_count: orders.length };
  }

  @Get('partner/payouts')
  getPayouts(@Req() req: { user: AuthClaims }) {
    return Array.from(this.store.payouts.values()).filter((p) => p.partner_id === req.user.sub);
  }

  @Put('partner/bank')
  updateBank(@Req() req: { user: AuthClaims }, @Body() body: { bank_label: string }) {
    const partner = this.getPartner(req.user.sub);
    partner.bank_account = body.bank_label;
    return { bank_account: partner.bank_account };
  }

  @Post('reviews/:id/reply')
  replyReview(@Req() req: { user: AuthClaims }, @Param('id') reviewId: string, @Body() body: { reply: string }) {
    const rev = this.store.reviews.get(reviewId);
    if (!rev || rev.partner_id !== req.user.sub) {
      throw new BusinessRuleException('NOT_FOUND', 'Review not found', HttpStatus.NOT_FOUND);
    }
    if (!body.reply.trim() || body.reply.trim().length > 300) {
      throw new BusinessRuleException('INVALID_REPLY', 'Reply must be 1 to 300 characters (BR-REV-03)', HttpStatus.BAD_REQUEST);
    }
    rev.partner_reply = body.reply.trim();
    return rev;
  }

  @Post('reviews/:id/report')
  reportReview(@Req() req: { user: AuthClaims }, @Param('id') reviewId: string) {
    const rev = this.store.reviews.get(reviewId);
    if (!rev || rev.partner_id !== req.user.sub) {
      throw new BusinessRuleException('NOT_FOUND', 'Review not found', HttpStatus.NOT_FOUND);
    }
    rev.reported_by_partner = true;
    rev.status = 'flagged';
    return rev;
  }
}
