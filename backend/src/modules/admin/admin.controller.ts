import { Body, Controller, Get, HttpStatus, Param, Patch, Post, Req, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { AuthClaims, JwtAuthGuard, RequireAdminRoles, RequireApp } from '../../common/auth.guard';
import { BusinessRuleException } from '../../common/errors';
import { StoreService } from '../../database/store.service';
import { OrdersService } from '../orders/orders.service';
import { SchedulerService } from '../workers/scheduler.service';

@ApiTags('Admin Operations (/admin/v1)')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@RequireApp('admin')
@Controller('admin/v1')
export class AdminController {
  constructor(
    private readonly store: StoreService,
    private readonly ordersService: OrdersService,
    private readonly scheduler: SchedulerService
  ) {}

  @Get('dashboard')
  @RequireAdminRoles('owner', 'admin', 'support', 'finance')
  getDashboard() {
    const partners = Array.from(this.store.partners.values());
    const orders = Array.from(this.store.orders.values());
    return {
      workforce: {
        total: partners.length,
        verified: partners.filter((p) => p.verification_status === 'approved').length,
        pending_verification: partners.filter((p) => p.verification_status === 'in_review').length,
        active: partners.filter((p) => p.is_available).length,
      },
      customers: {
        total: Array.from(this.store.users.values()).filter((u) => u.role === 'customer').length,
      },
      orders: {
        total: orders.length,
        completed: orders.filter((o) => o.status === 'completed' || o.status === 'invoiced').length,
        in_progress: orders.filter((o) => o.status === 'in_progress' || o.status === 'on_the_way' || o.status === 'arrived').length,
      },
    };
  }

  @Get('orders')
  @RequireAdminRoles('owner', 'admin', 'support', 'finance')
  listOrders() {
    return Array.from(this.store.orders.values());
  }

  @Post('orders/:id/reassign')
  @RequireAdminRoles('owner', 'admin', 'support')
  reassignOrder(@Req() req: { user: AuthClaims }, @Param('id') id: string, @Body() body: { partner_id: string }) {
    const order = this.store.orders.get(id);
    const nextPartner = this.store.partners.get(body.partner_id);
    if (!order || !nextPartner) {
      throw new BusinessRuleException('NOT_FOUND', 'Order or partner not found', HttpStatus.NOT_FOUND);
    }
    if (order.status !== 'confirmed' && order.status !== 'on_the_way') {
      throw new BusinessRuleException('INVALID_STATE', 'Reassign only available when confirmed or on_the_way (BR-ADM-02)', HttpStatus.CONFLICT);
    }
    const prev = order.partner_id;
    order.partner_id = nextPartner.user_id;
    // BR-ADM-02 / T-08: stage preserved, old partner gets no strike
    this.store.recordAudit(req.user.name, req.user.role, 'order.reassign', id, { partner_id: prev }, { partner_id: nextPartner.user_id, stage: order.stage });
    return order;
  }

  @Get('workers')
  @RequireAdminRoles('owner', 'admin', 'support')
  listWorkers() {
    return Array.from(this.store.partners.values());
  }

  @Post('workers/:id/kyc/approve')
  @RequireAdminRoles('owner', 'admin')
  approveKyc(
    @Req() req: { user: AuthClaims },
    @Param('id') id: string,
    @Body() body: { checklist: Record<string, boolean>; note?: string }
  ) {
    const partner = this.store.partners.get(id);
    if (!partner) throw new BusinessRuleException('NOT_FOUND', 'Worker not found', HttpStatus.NOT_FOUND);
    const required = ['aadhaar_readable', 'name_matches', 'photo_matches', 'background_clear', 'bank_verified'];
    const allTicked = required.every((k) => Boolean(body.checklist?.[k]));
    if (!allTicked) {
      throw new BusinessRuleException('CHECKLIST_INCOMPLETE', 'All checklist items must be ticked (BR-ONB-04)', HttpStatus.UNPROCESSABLE_ENTITY);
    }
    const prev = partner.verification_status;
    partner.verification_status = 'approved';
    this.store.recordAudit(req.user.name, req.user.role, 'worker.kyc_approve', id, { verification_status: prev }, { verification_status: 'approved' });
    return { partner, badges: ['ID Verified', 'Background Checked'] };
  }

  @Post('workers/:id/kyc/reject')
  @RequireAdminRoles('owner', 'admin')
  rejectKyc(@Req() req: { user: AuthClaims }, @Param('id') id: string, @Body() body: { reason: string }) {
    if (!body.reason?.trim()) throw new BusinessRuleException('REASON_REQUIRED', 'Reason required', HttpStatus.UNPROCESSABLE_ENTITY);
    const partner = this.store.partners.get(id);
    if (!partner) throw new BusinessRuleException('NOT_FOUND', 'Worker not found', HttpStatus.NOT_FOUND);
    const prev = partner.verification_status;
    partner.verification_status = 'rejected';
    if (partner.kyc) partner.kyc.reason = body.reason;
    this.store.recordAudit(req.user.name, req.user.role, 'worker.kyc_reject', id, { verification_status: prev }, { verification_status: 'rejected', reason: body.reason });
    return partner;
  }

  @Post('workers/:id/suspend')
  @RequireAdminRoles('owner', 'admin')
  suspendWorker(@Req() req: { user: AuthClaims }, @Param('id') id: string, @Body() body: { reason: string }) {
    const partner = this.store.partners.get(id);
    if (!partner) throw new BusinessRuleException('NOT_FOUND', 'Worker not found', HttpStatus.NOT_FOUND);
    const prev = partner.verification_status;
    partner.verification_status = 'suspended';
    partner.is_available = false;
    this.store.recordAudit(req.user.name, req.user.role, 'worker.suspend', id, { verification_status: prev }, { verification_status: 'suspended', reason: body.reason });
    return partner;
  }

  @Get('accounting/summary')
  @RequireAdminRoles('owner', 'finance')
  getAccountingSummary() {
    const orders = Array.from(this.store.orders.values());
    const gross = orders.reduce((acc, o) => acc + o.price.total, 0);
    return { gross_bookings_paise: gross, payouts: Array.from(this.store.payouts.values()) };
  }

  @Post('payouts/batch/run')
  @RequireAdminRoles('owner', 'finance')
  runWeeklyPayoutBatch(@Req() req: { user: AuthClaims }, @Body() body: { fail_partner_ids?: string[] }) {
    const res = this.scheduler.runWeeklyPayoutBatch(new Set(body.fail_partner_ids ?? []));
    this.store.recordAudit(req.user.name, req.user.role, 'payout.batch_run', res.week_label, {}, res);
    return res;
  }

  @Post('reviews/:id/hide')
  @RequireAdminRoles('owner', 'admin', 'support')
  hideReview(@Req() req: { user: AuthClaims }, @Param('id') id: string) {
    const rev = this.store.reviews.get(id);
    if (!rev) throw new BusinessRuleException('NOT_FOUND', 'Review not found', HttpStatus.NOT_FOUND);
    const prev = rev.status;
    rev.status = 'hidden';
    // T-10 / BR-REV-04: recompute partner Bayesian rating excluding hidden reviews
    this.ordersService.recomputePartnerRating(rev.partner_id);
    this.store.recordAudit(req.user.name, req.user.role, 'review.hide', id, { status: prev }, { status: 'hidden' });
    return rev;
  }

  @Get('team')
  @RequireAdminRoles('owner')
  getTeam() {
    return Array.from(this.store.adminUsers.values());
  }

  @Get('audit-logs')
  @RequireAdminRoles('owner')
  getAuditLogs() {
    return this.store.auditLogs;
  }

  @Patch('categories/:id')
  @RequireAdminRoles('owner', 'admin')
  updateCategory(@Req() req: { user: AuthClaims }, @Param('id') id: string, @Body() body: { is_active?: boolean; min_hourly?: number; max_hourly?: number }) {
    const cat = this.store.categories.get(id);
    if (!cat) throw new BusinessRuleException('NOT_FOUND', 'Category not found', HttpStatus.NOT_FOUND);
    const before = { ...cat };
    if (body.is_active !== undefined) cat.is_active = body.is_active;
    if (body.min_hourly !== undefined) cat.min_hourly = body.min_hourly;
    if (body.max_hourly !== undefined) cat.max_hourly = body.max_hourly;
    this.store.recordAudit(req.user.name, req.user.role, 'category.update', id, before, { ...cat });
    return cat;
  }
}
