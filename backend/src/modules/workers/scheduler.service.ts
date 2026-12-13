import { Injectable } from '@nestjs/common';
import crypto from 'crypto';
import { StoreService } from '../../database/store.service';
import { PayoutEntity } from '../../database/types';

/**
 * BullMQ / Scheduler job handlers implementing Section 16 of
 * ZervGo_Platform_Workflows_and_Logic.pdf.
 */
@Injectable()
export class SchedulerService {
  constructor(private readonly store: StoreService) {}

  /** request_expiry: 2:30 after request -> mark expired, auto-refund, offer alternatives (T-04) */
  expireRequestedOrder(orderId: string) {
    const order = this.store.orders.get(orderId);
    if (!order || order.status !== 'requested') return null;

    order.status = 'expired';
    if (order.payment_status === 'paid') {
      order.payment_status = 'refunded';
    }
    order.events.push({ stage: 0, status: 'expired', at: new Date().toISOString(), actor: 'scheduler' });

    const alternatives = Array.from(this.store.partners.values())
      .filter((p) => p.user_id !== order.partner_id && p.verification_status === 'approved' && p.category_ids.includes(order.category_id))
      .map((p) => ({ id: p.user_id, name: p.display_name }));

    return { order_id: order.id, status: order.status, payment_status: order.payment_status, alternatives };
  }

  /** auto_confirm: 2h after completed -> mark invoiced & credit earnings */
  autoConfirmCompletedOrders() {
    const updated: string[] = [];
    for (const order of this.store.orders.values()) {
      if (order.status === 'completed') {
        order.status = 'invoiced';
        order.stage = 6;
        updated.push(order.id);
      }
    }
    return updated;
  }

  /** weekly_payout_batch: Monday 00:00 IST, min Rs. 100 (10000 paise) (BR-PAY-04, T-09) */
  runWeeklyPayoutBatch(failPartnerIds: Set<string> = new Set()) {
    const byPartner = new Map<string, number>();
    for (const order of this.store.orders.values()) {
      if (order.partner_id && (order.status === 'completed' || order.status === 'invoiced') && order.payment_method !== 'pay_after_service') {
        byPartner.set(order.partner_id, (byPartner.get(order.partner_id) ?? 0) + order.price.subtotal);
      }
    }

    const weekLabel = new Date().toISOString().slice(0, 10);
    const created: PayoutEntity[] = [];
    let failedCount = 0;

    for (const [partnerId, amount] of byPartner.entries()) {
      if (amount < 10000) continue; // carried forward below Rs. 100
      const failed = failPartnerIds.has(partnerId);
      if (failed) failedCount++;
      const payout: PayoutEntity = {
        id: `pay_${crypto.randomBytes(4).toString('hex')}`,
        partner_id: partnerId,
        week_label: weekLabel,
        amount,
        status: failed ? 'failed' : 'paid',
        retry_count: failed ? 1 : 0,
        created_at: new Date().toISOString(),
      };
      this.store.payouts.set(payout.id, payout);
      created.push(payout);
    }

    const batchStatus = failedCount > 0 ? 'partially_paid' : 'paid';
    return { week_label: weekLabel, batch_status: batchStatus, payouts: created, failed_count: failedCount };
  }
}
