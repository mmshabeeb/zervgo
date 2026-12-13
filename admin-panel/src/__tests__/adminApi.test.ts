import { beforeEach, describe, expect, it } from 'vitest';
import { adminApi, ApiError, resetMockStore } from '../api/adminApi';
import { formatInr } from '../utils/format';

describe('ZervGo Admin formatting & business rules', () => {
  beforeEach(() => {
    resetMockStore();
  });

  it('formats integer paise with half-up rounding to whole rupees (BR-PRICE-03)', () => {
    expect(formatInr(104700)).toBe('₹1,047');
    expect(formatInr(98420000)).toBe('₹9,84,200');
    expect(formatInr(10050)).toBe('₹101');
    expect(formatInr(10049)).toBe('₹100');
  });

  it('enforces RBAC 403 across unauthorized roles', async () => {
    await expect(adminApi.getAccounting('support')).rejects.toThrow(ApiError);
    await expect(adminApi.getAccounting('admin')).rejects.toMatchObject({ status: 403 });
    await expect(adminApi.getTeam('finance')).rejects.toMatchObject({ status: 403 });
    await expect(
      adminApi.decideWorkerKyc('support', 'Dev', 'w_priya', 'approve', {
        aadhaarReadable: true,
        nameMatches: true,
        photoMatches: true,
        backgroundClear: true,
        bankVerified: true,
      }, '')
    ).rejects.toMatchObject({ status: 403 });
  });

  it('requires complete KYC checklist before approval (BR-ONB-04)', async () => {
    await expect(
      adminApi.decideWorkerKyc(
        'owner',
        'Owner',
        'w_priya',
        'approve',
        {
          aadhaarReadable: true,
          nameMatches: true,
          photoMatches: true,
          backgroundClear: false,
          bankVerified: true,
        },
        ''
      )
    ).rejects.toMatchObject({ status: 422 });

    const approved = await adminApi.decideWorkerKyc(
      'owner',
      'Owner',
      'w_priya',
      'approve',
      {
        aadhaarReadable: true,
        nameMatches: true,
        photoMatches: true,
        backgroundClear: true,
        bankVerified: true,
      },
      ''
    );
    expect(approved.verificationStatus).toBe('approved');
    const logs = await adminApi.getAuditLogs('owner');
    expect(logs[0].action).toBe('worker.kyc_approve');
  });

  it('enforces case-insensitive promo uniqueness and prevents demoting last Owner', async () => {
    await expect(
      adminApi.createPromo('admin', 'Asha', {
        code: 'zerv100',
        type: 'flat',
        value: 100,
        appliesTo: 'All services',
        minOrderPaise: 50000,
        validUntil: '31 Dec',
        usageLimit: 100,
      })
    ).rejects.toMatchObject({ status: 422 });

    await expect(adminApi.updateMemberRole('owner', 'Owner', 'tm_1', 'admin')).rejects.toMatchObject({
      status: 422,
    });
  });
});
