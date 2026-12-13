import { Body, Controller, Get, Headers, HttpCode, Param, Post, Query, Req, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { AuthClaims, JwtAuthGuard, RequireApp } from '../../common/auth.guard';
import { StoreService } from '../../database/store.service';
import { OrdersService } from './orders.service';

@ApiTags('Bookings, Orders & Payments')
@Controller('v1')
export class OrdersController {
  constructor(
    private readonly ordersService: OrdersService,
    private readonly store: StoreService
  ) {}

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @RequireApp('customer')
  @Post('bookings/draft')
  @HttpCode(200)
  createDraft(@Req() req: { user: AuthClaims }, @Body() body: Parameters<OrdersService['createDraft']>[1]) {
    return this.ordersService.createDraft(req.user.sub, body);
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @RequireApp('customer')
  @Post('promos/validate')
  @HttpCode(200)
  validatePromo(@Body() body: { code: string; subtotal_paise: number }) {
    return this.ordersService.validatePromo(body.code, body.subtotal_paise);
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @RequireApp('customer')
  @Post('orders')
  createOrder(
    @Req() req: { user: AuthClaims },
    @Headers('idempotency-key') idempotencyKey: string | undefined,
    @Body() body: Parameters<OrdersService['createOrder']>[2]
  ) {
    return this.ordersService.createOrder(req.user.sub, idempotencyKey, body);
  }

  @Post('payments/webhook')
  @HttpCode(200)
  paymentWebhook(@Body() body: { webhook_id: string; order_id: string; event: 'payment.captured' | 'payment.failed' }) {
    return this.ordersService.handlePaymentWebhook(body.webhook_id, body.order_id, body.event);
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @RequireApp('customer')
  @Get('orders')
  listCustomerOrders(@Req() req: { user: AuthClaims }, @Query('status') status?: string) {
    return Array.from(this.store.orders.values()).filter(
      (o) => o.customer_id === req.user.sub && (!status || o.status === status)
    );
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @RequireApp('customer')
  @Get('orders/:id')
  getOrder(@Req() req: { user: AuthClaims }, @Param('id') id: string) {
    return this.ordersService.getCustomerOrder(req.user.sub, id);
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @RequireApp('customer')
  @Post('orders/:id/cancel')
  cancelOrder(@Req() req: { user: AuthClaims }, @Param('id') id: string, @Body() body: { reason?: string }) {
    return this.ordersService.cancelByCustomer(req.user.sub, id, body.reason ?? 'Customer cancelled');
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @RequireApp('customer')
  @Post('orders/:id/review')
  reviewOrder(@Req() req: { user: AuthClaims }, @Param('id') id: string, @Body() body: { rating: number; text?: string; photos?: string[] }) {
    return this.ordersService.createReview(req.user.sub, id, body);
  }

  // Partner Job Lifecycle Endpoints
  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @RequireApp('partner')
  @Get('partner/jobs')
  listPartnerJobs(@Req() req: { user: AuthClaims }) {
    return Array.from(this.store.orders.values()).filter((o) => o.partner_id === req.user.sub);
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @RequireApp('partner')
  @Post('partner/requests/:id/accept')
  accept(@Req() req: { user: AuthClaims }, @Param('id') id: string) {
    return this.ordersService.acceptRequest(req.user.sub, id);
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @RequireApp('partner')
  @Post('partner/requests/:id/decline')
  decline(@Req() req: { user: AuthClaims }, @Param('id') id: string) {
    return this.ordersService.declineRequest(req.user.sub, id);
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @RequireApp('partner')
  @Post('partner/jobs/:id/start-trip')
  startTrip(@Req() req: { user: AuthClaims }, @Param('id') id: string) {
    return this.ordersService.startTrip(req.user.sub, id);
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @RequireApp('partner')
  @Post('partner/jobs/:id/arrive')
  arrive(@Req() req: { user: AuthClaims }, @Param('id') id: string) {
    return this.ordersService.arrive(req.user.sub, id);
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @RequireApp('partner')
  @Post('partner/jobs/:id/verify-otp')
  verifyOtp(@Req() req: { user: AuthClaims }, @Param('id') id: string, @Body() body: { otp: string }) {
    return this.ordersService.verifyServiceOtp(req.user.sub, id, body.otp);
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @RequireApp('partner')
  @Post('partner/jobs/:id/complete')
  complete(@Req() req: { user: AuthClaims }, @Param('id') id: string) {
    return this.ordersService.completeJob(req.user.sub, id);
  }
}
