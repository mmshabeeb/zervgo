import { Body, Controller, Delete, Get, HttpStatus, Param, Patch, Post, Req, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import crypto from 'crypto';
import { AuthClaims, JwtAuthGuard, RequireApp } from '../../common/auth.guard';
import { BusinessRuleException } from '../../common/errors';
import { haversineKm } from '../../common/validation';
import { StoreService } from '../../database/store.service';

@ApiTags('Customer Profile & Social')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@RequireApp('customer')
@Controller('v1')
export class UsersController {
  constructor(private readonly store: StoreService) {}

  @Get('me')
  getMe(@Req() req: { user: AuthClaims }) {
    const user = this.store.users.get(req.user.sub);
    if (!user) throw new BusinessRuleException('NOT_FOUND', 'User not found', HttpStatus.NOT_FOUND);
    const addresses = Array.from(this.store.addresses.values()).filter((a) => a.customer_id === user.id);
    return { user, default_address: addresses.find((a) => a.is_default) ?? addresses[0] ?? null };
  }

  @Patch('me')
  updateMe(@Req() req: { user: AuthClaims }, @Body() body: { name?: string; email?: string; theme_pref?: 'light' | 'dark' | 'system' }) {
    const user = this.store.users.get(req.user.sub);
    if (!user) throw new BusinessRuleException('NOT_FOUND', 'User not found', HttpStatus.NOT_FOUND);
    if (body.name) user.name = body.name.trim();
    if (body.email !== undefined) user.email = body.email;
    if (body.theme_pref) user.theme_pref = body.theme_pref;
    return { user };
  }

  @Delete('me')
  deleteMe(@Req() req: { user: AuthClaims }) {
    const user = this.store.users.get(req.user.sub);
    if (user) {
      user.name = 'Deleted User';
      user.phone = `+9100000${user.id.slice(-5)}`;
      user.email = undefined;
      user.status = 'blocked';
    }
    return { deleted: true };
  }

  @Get('addresses')
  listAddresses(@Req() req: { user: AuthClaims }) {
    return Array.from(this.store.addresses.values()).filter((a) => a.customer_id === req.user.sub);
  }

  @Post('addresses')
  createAddress(
    @Req() req: { user: AuthClaims },
    @Body() body: { label: string; flat: string; street: string; area: string; pincode: string; city: string; lat: number; lng: number }
  ) {
    if (!/^[1-9]\d{5}$/.test(body.pincode)) {
      throw new BusinessRuleException('INVALID_PINCODE', 'Pincode must be 6 digits starting 1-9', HttpStatus.BAD_REQUEST);
    }
    const existing = Array.from(this.store.addresses.values()).filter((a) => a.customer_id === req.user.sub);
    // Duplicate address within 20 m check
    const dup = existing.find((a) => haversineKm(a.lat, a.lng, body.lat, body.lng) * 1000 <= 20);
    if (dup) {
      throw new BusinessRuleException('DUPLICATE_ADDRESS', 'Address already saved within 20m', HttpStatus.CONFLICT, { existing_id: dup.id });
    }
    const addr = {
      id: `a_${crypto.randomBytes(3).toString('hex')}`,
      customer_id: req.user.sub,
      ...body,
      is_default: existing.length === 0,
    };
    this.store.addresses.set(addr.id, addr);
    return addr;
  }

  @Delete('addresses/:id')
  deleteAddress(@Req() req: { user: AuthClaims }, @Param('id') id: string) {
    const addr = this.store.addresses.get(id);
    if (!addr || addr.customer_id !== req.user.sub) {
      throw new BusinessRuleException('NOT_FOUND', 'Address not found', HttpStatus.NOT_FOUND);
    }
    this.store.addresses.delete(id);
    return { deleted: true };
  }

  @Get('favorites')
  listFavorites(@Req() req: { user: AuthClaims }) {
    const ids = Array.from(this.store.favorites)
      .filter((k) => k.startsWith(`${req.user.sub}:`))
      .map((k) => k.split(':')[1]);
    return ids.map((pid) => this.store.partners.get(pid)).filter(Boolean);
  }

  @Post('favorites')
  addFavorite(@Req() req: { user: AuthClaims }, @Body() body: { partner_id: string }) {
    this.store.favorites.add(`${req.user.sub}:${body.partner_id}`);
    return { favorited: true };
  }

  @Delete('favorites/:id')
  removeFavorite(@Req() req: { user: AuthClaims }, @Param('id') partnerId: string) {
    this.store.favorites.delete(`${req.user.sub}:${partnerId}`);
    return { favorited: false };
  }
}
