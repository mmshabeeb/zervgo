import 'reflect-metadata';
import { INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import request from 'supertest';
import { AppModule } from '../src/app.module';
import { ApiExceptionFilter } from '../src/common/errors';
import { StoreService } from '../src/database/store.service';
import { SchedulerService } from '../src/modules/workers/scheduler.service';

describe('ZervGo Platform Backend Acceptance Suite (T-01 to T-11)', () => {
  let app: INestApplication;
  let store: StoreService;
  let scheduler: SchedulerService;

  beforeAll(async () => {
    const mod = await Test.createTestingModule({ imports: [AppModule] }).compile();
    app = mod.createNestApplication();
    app.useGlobalFilters(new ApiExceptionFilter());
    await app.init();
    store = app.get(StoreService);
    scheduler = app.get(SchedulerService);
  });

  afterAll(async () => {
    await app.close();
  });

  beforeEach(() => {
    store.reset();
  });

  async function loginCustomer(phone = '9876543210') {
    await request(app.getHttpServer()).post('/v1/auth/otp/send').send({ phone, app: 'customer' }).expect(201);
    const res = await request(app.getHttpServer())
      .post('/v1/auth/otp/verify')
      .send({ phone, code: '4827', app: 'customer', device_id: 'dev_c1' })
      .expect(201);
    return res.body as { access_token: string; refresh_token: string; user: { id: string } };
  }

  async function loginPartner(phone = '9876543210') {
    await request(app.getHttpServer()).post('/v1/auth/otp/send').send({ phone, app: 'partner' }).expect(201);
    const res = await request(app.getHttpServer())
      .post('/v1/auth/otp/verify')
      .send({ phone, code: '4827', app: 'partner', device_id: 'dev_p1' })
      .expect(201);
    return res.body as { access_token: string; refresh_token: string; user: { id: string } };
  }

  async function loginAdmin(email = 'owner@zervgo.example') {
    const res = await request(app.getHttpServer())
      .post('/admin/v1/auth/login')
      .send({ email, password: 'secret', totp_code: '123456' })
      .expect(201);
    return res.body.access_token as string;
  }

  it('enforces app separation (BR-AUTH-05) and refresh token reuse revocation (BR-AUTH-03)', async () => {
    const cust = await loginCustomer();
    // Customer token rejected on partner & admin routes
    await request(app.getHttpServer())
      .get('/v1/partner/me')
      .set('Authorization', `Bearer ${cust.access_token}`)
      .expect(403);
    await request(app.getHttpServer())
      .get('/admin/v1/dashboard')
      .set('Authorization', `Bearer ${cust.access_token}`)
      .expect(403);

    // First refresh succeeds, second reuse of old refresh token fails & revokes family
    const r1 = await request(app.getHttpServer())
      .post('/v1/auth/refresh')
      .send({ refresh_token: cust.refresh_token })
      .expect(201);
    await request(app.getHttpServer())
      .post('/v1/auth/refresh')
      .send({ refresh_token: cust.refresh_token })
      .expect(401);
    await request(app.getHttpServer())
      .post('/v1/auth/refresh')
      .send({ refresh_token: r1.body.refresh_token })
      .expect(401);
  });

  it('T-01 & T-02: partner completes wizard (80% without KYC), submits KYC, admin approves -> can go online', async () => {
    const partnerAuth = await loginPartner('9111122222');
    const token = partnerAuth.access_token;

    await request(app.getHttpServer())
      .put('/v1/partner/me/categories')
      .set('Authorization', `Bearer ${token}`)
      .send({ category_ids: ['c_ac'] })
      .expect(200);

    await request(app.getHttpServer())
      .put('/v1/partner/me/profile')
      .set('Authorization', `Bearer ${token}`)
      .send({
        display_name: 'Arun Tech',
        years_exp: 4,
        about: 'Specialist in split AC servicing, gas top-up and residential electrical fixes.',
        languages: ['English', 'Kannada'],
        work_photos: ['1.jpg', '2.jpg', '3.jpg'],
      })
      .expect(200);

    await request(app.getHttpServer())
      .put('/v1/partner/me/service-area')
      .set('Authorization', `Bearer ${token}`)
      .send({ lat: 12.9784, lng: 77.6408, address: 'Indiranagar', city: 'Bengaluru', radius_km: 10 })
      .expect(200);

    await request(app.getHttpServer())
      .put('/v1/partner/me/pricing')
      .set('Authorization', `Bearer ${token}`)
      .send({ category_id: 'c_ac', hourly: 34900, halfDay: 120000, daily: 220000, weekly: 1250000, contractTypes: ['per_hour'] })
      .expect(200);

    await request(app.getHttpServer())
      .put('/v1/partner/me/preferences')
      .set('Authorization', `Bearer ${token}`)
      .send({ flags: { owns_tools: true }, work_modes: ['hourly'] })
      .expect(200);

    const comp80 = await request(app.getHttpServer())
      .put('/v1/partner/me/availability')
      .set('Authorization', `Bearer ${token}`)
      .send({ working_days: ['Monday', 'Tuesday'] })
      .expect(200);

    // T-01: 80% completeness, cannot go online
    expect(comp80.body.percent).toBe(80);
    expect(comp80.body.can_go_online).toBe(false);
    await request(app.getHttpServer())
      .post('/v1/partner/me/online')
      .set('Authorization', `Bearer ${token}`)
      .send({ is_available: true })
      .expect(422);

    // Submit KYC with valid Verhoeff Aadhaar
    const comp100 = await request(app.getHttpServer())
      .post('/v1/partner/me/kyc')
      .set('Authorization', `Bearer ${token}`)
      .send({ front_key: 'f.jpg', back_key: 'b.jpg', number: '234123412346', consent: true })
      .expect(201);
    expect(comp100.body.percent).toBe(100);
    expect(comp100.body.verification_status).toBe('in_review');

    // T-02: Admin approves with complete checklist
    const adminToken = await loginAdmin();
    const approveRes = await request(app.getHttpServer())
      .post(`/admin/v1/workers/${partnerAuth.user.id}/kyc/approve`)
      .set('Authorization', `Bearer ${adminToken}`)
      .send({
        checklist: {
          aadhaar_readable: true,
          name_matches: true,
          photo_matches: true,
          background_clear: true,
          bank_verified: true,
        },
      })
      .expect(201);
    expect(approveRes.body.badges).toEqual(['ID Verified', 'Background Checked']);

    const onlineRes = await request(app.getHttpServer())
      .post('/v1/partner/me/online')
      .set('Authorization', `Bearer ${token}`)
      .send({ is_available: true })
      .expect(201);
    expect(onlineRes.body.is_available).toBe(true);
  });

  it('T-03, T-05, T-07 & T-10: full booking, expired promo (422), Service OTP lock, and review hide', async () => {
    const cust = await loginCustomer();
    const partner = await loginPartner('9876543210'); // p_81 Suresh Kumar
    const adminToken = await loginAdmin();

    // Draft pricing (3 hrs * 34900 = 104700)
    const draft = await request(app.getHttpServer())
      .post('/v1/bookings/draft')
      .set('Authorization', `Bearer ${cust.access_token}`)
      .send({ partner_id: 'p_81', category_id: 'c_ac', mode: 'hourly', date: '2026-12-15', start_time: '10:00', hours: 3 })
      .expect(200);
    expect(draft.body.price.subtotal).toBe(104700);

    // T-07: expired promo returns 422
    await request(app.getHttpServer())
      .post('/v1/promos/validate')
      .set('Authorization', `Bearer ${cust.access_token}`)
      .send({ code: 'EXPIRED10', subtotal_paise: 104700 })
      .expect(422);

    // T-03: Create order with ZERV100 (10000 discount -> 94700) & capture via webhook
    const created = await request(app.getHttpServer())
      .post('/v1/orders')
      .set('Authorization', `Bearer ${cust.access_token}`)
      .set('Idempotency-Key', 'idem-1001')
      .send({ draft_id: draft.body.draft_id, address_id: 'a_17', promo_code: 'ZERV100', payment_method: 'upi' })
      .expect(201);
    const orderId = created.body.order.id as string;
    expect(created.body.order.price.total).toBe(94700);

    await request(app.getHttpServer())
      .post('/v1/payments/webhook')
      .send({ webhook_id: 'wh_1', order_id: orderId, event: 'payment.captured' })
      .expect(200);

    // Partner accepts -> stage 1 & conversation created
    await request(app.getHttpServer())
      .post(`/v1/partner/requests/${orderId}/accept`)
      .set('Authorization', `Bearer ${partner.access_token}`)
      .expect(201);

    const convs = await request(app.getHttpServer())
      .get('/v1/conversations')
      .set('Authorization', `Bearer ${cust.access_token}`)
      .expect(200);
    expect(convs.body.length).toBe(1);

    // Trip start -> arrive -> OTP visible to customer at stage 3
    await request(app.getHttpServer())
      .post(`/v1/partner/jobs/${orderId}/start-trip`)
      .set('Authorization', `Bearer ${partner.access_token}`)
      .expect(201);

    const beforeArrive = await request(app.getHttpServer())
      .get(`/v1/orders/${orderId}`)
      .set('Authorization', `Bearer ${cust.access_token}`)
      .expect(200);
    expect(beforeArrive.body.service_otp).toBeNull();

    await request(app.getHttpServer())
      .post(`/v1/partner/jobs/${orderId}/arrive`)
      .set('Authorization', `Bearer ${partner.access_token}`)
      .expect(201);

    const atArrive = await request(app.getHttpServer())
      .get(`/v1/orders/${orderId}`)
      .set('Authorization', `Bearer ${cust.access_token}`)
      .expect(200);
    expect(atArrive.body.service_otp).toBe('4827');

    // T-05: 5 wrong OTP attempts lock entry
    for (let i = 0; i < 5; i++) {
      await request(app.getHttpServer())
        .post(`/v1/partner/jobs/${orderId}/verify-otp`)
        .set('Authorization', `Bearer ${partner.access_token}`)
        .send({ otp: '9999' })
        .expect(400);
    }
    await request(app.getHttpServer())
      .post(`/v1/partner/jobs/${orderId}/verify-otp`)
      .set('Authorization', `Bearer ${partner.access_token}`)
      .send({ otp: '4827' })
      .expect(429);

    // Reset lock for test continuation -> verify correct OTP -> complete
    store.orders.get(orderId)!.otp_locked_until = undefined;
    store.orders.get(orderId)!.otp_attempts = 0;
    await request(app.getHttpServer())
      .post(`/v1/partner/jobs/${orderId}/verify-otp`)
      .set('Authorization', `Bearer ${partner.access_token}`)
      .send({ otp: '4827' })
      .expect(201);
    await request(app.getHttpServer())
      .post(`/v1/partner/jobs/${orderId}/complete`)
      .set('Authorization', `Bearer ${partner.access_token}`)
      .expect(201);

    // T-10: Customer reviews -> Admin hides -> rating recomputed
    const rev = await request(app.getHttpServer())
      .post(`/v1/orders/${orderId}/review`)
      .set('Authorization', `Bearer ${cust.access_token}`)
      .send({ rating: 1, text: 'Rude behaviour' })
      .expect(201);

    await request(app.getHttpServer())
      .post(`/admin/v1/reviews/${rev.body.id}/hide`)
      .set('Authorization', `Bearer ${adminToken}`)
      .expect(201);
    expect(store.partners.get('p_81')!.rating_count).toBe(0);
    expect(store.partners.get('p_81')!.rating_avg).toBe(4.0);
  });

  it('T-04, T-06, T-08, T-09 & T-11: expiry auto-refund, 20% cancel fee, reassign, partial payout, and outside radius', async () => {
    const cust = await loginCustomer();
    const partner = await loginPartner('9876543210');
    const adminToken = await loginAdmin();

    // T-11: Outside partner radius (lat 13.5 is > 10km from Indiranagar)
    const outside = await request(app.getHttpServer())
      .get('/v1/partners/p_81?lat=13.5000&lng=77.6408')
      .expect(200);
    expect(outside.body.within_service_area).toBe(false);
    expect(outside.body.book_disabled_reason).toBe('Outside service area');

    // T-04: Request expires after 2:30 -> auto-refund & alternatives offered
    const d1 = await request(app.getHttpServer())
      .post('/v1/bookings/draft')
      .set('Authorization', `Bearer ${cust.access_token}`)
      .send({ partner_id: 'p_81', category_id: 'c_ac', mode: 'hourly', date: '2026-12-16', start_time: '11:00', hours: 2 })
      .expect(200);
    const o1 = await request(app.getHttpServer())
      .post('/v1/orders')
      .set('Authorization', `Bearer ${cust.access_token}`)
      .set('Idempotency-Key', 'idem-exp')
      .send({ draft_id: d1.body.draft_id, address_id: 'a_17', payment_method: 'upi' })
      .expect(201);
    await request(app.getHttpServer())
      .post('/v1/payments/webhook')
      .send({ webhook_id: 'wh_exp', order_id: o1.body.order.id, event: 'payment.captured' })
      .expect(200);
    const expRes = scheduler.expireRequestedOrder(o1.body.order.id);
    expect(expRes?.status).toBe('expired');
    expect(expRes?.payment_status).toBe('refunded');
    expect(expRes?.alternatives.some((a) => a.id === 'p_82')).toBe(true);

    // T-08 & T-06: Order on_the_way -> Admin reassigns preserving stage -> Customer cancels (20% fee)
    const d2 = await request(app.getHttpServer())
      .post('/v1/bookings/draft')
      .set('Authorization', `Bearer ${cust.access_token}`)
      .send({ partner_id: 'p_81', category_id: 'c_ac', mode: 'hourly', date: '2026-12-17', start_time: '12:00', hours: 2 })
      .expect(200);
    const o2 = await request(app.getHttpServer())
      .post('/v1/orders')
      .set('Authorization', `Bearer ${cust.access_token}`)
      .set('Idempotency-Key', 'idem-re')
      .send({ draft_id: d2.body.draft_id, address_id: 'a_17', payment_method: 'pay_after_service' })
      .expect(201);
    const oid2 = o2.body.order.id as string;

    await request(app.getHttpServer()).post(`/v1/partner/requests/${oid2}/accept`).set('Authorization', `Bearer ${partner.access_token}`).expect(201);
    await request(app.getHttpServer()).post(`/v1/partner/jobs/${oid2}/start-trip`).set('Authorization', `Bearer ${partner.access_token}`).expect(201);

    const reassigned = await request(app.getHttpServer())
      .post(`/admin/v1/orders/${oid2}/reassign`)
      .set('Authorization', `Bearer ${adminToken}`)
      .send({ partner_id: 'p_82' })
      .expect(201);
    expect(reassigned.body.partner_id).toBe('p_82');
    expect(reassigned.body.stage).toBe(2);

    const cancelRes = await request(app.getHttpServer())
      .post(`/v1/orders/${oid2}/cancel`)
      .set('Authorization', `Bearer ${cust.access_token}`)
      .send({ reason: 'Changed plans' })
      .expect(201);
    expect(cancelRes.body.partner_fee_paise).toBe(Math.round(69800 * 0.2));

    // T-09: Weekly payout run with one failed transfer -> partially_paid
    store.orders.set('ZG_PAID_1', {
      id: 'ZG_PAID_1',
      customer_id: cust.user.id,
      partner_id: 'p_81',
      category_id: 'c_ac',
      mode: 'hourly',
      start_at: '2026-12-14T10:00:00Z',
      hours: 2,
      address_snapshot: { id: 'a_17', label: 'Home', address: 'Indiranagar', lat: 12.9784, lng: 77.6408, city: 'Bengaluru' },
      price: { subtotal: 69800, promo: 0, total: 69800 },
      payment_method: 'upi',
      payment_status: 'paid',
      status: 'invoiced',
      stage: 6,
      otp_attempts: 0,
      events: [],
      created_at: new Date().toISOString(),
    });
    const payoutRes = await request(app.getHttpServer())
      .post('/admin/v1/payouts/batch/run')
      .set('Authorization', `Bearer ${adminToken}`)
      .send({ fail_partner_ids: ['p_81'] })
      .expect(201);
    expect(payoutRes.body.batch_status).toBe('partially_paid');
    expect(payoutRes.body.failed_count).toBe(1);
  });
});
