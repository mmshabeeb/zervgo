import { Body, Controller, Get, HttpStatus, Param, Post, Query } from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { BusinessRuleException } from '../../common/errors';
import {
  computeBayesianRating,
  computeRecommendedScore,
  estimateEtaMinutes,
  haversineKm,
} from '../../common/validation';
import { StoreService } from '../../database/store.service';

@ApiTags('Discovery & Matching')
@Controller('v1')
export class DiscoveryController {
  constructor(private readonly store: StoreService) {}

  @Get('categories')
  listCategories() {
    return Array.from(this.store.categories.values())
      .filter((c) => c.is_active)
      .sort((a, b) => a.sort_order - b.sort_order);
  }

  @Get('home')
  getHome(@Query('lat') latStr?: string, @Query('lng') lngStr?: string) {
    const lat = Number(latStr ?? 12.9784);
    const lng = Number(lngStr ?? 77.6408);
    const categories = this.listCategories().slice(0, 7);
    const partners = this.queryEligiblePartners({ lat, lng });
    return { categories, top_rated: partners.slice(0, 5), unread_count: 1 };
  }

  @Get('partners')
  listPartners(
    @Query('category') category?: string,
    @Query('lat') latStr?: string,
    @Query('lng') lngStr?: string,
    @Query('sort') sort = 'recommended'
  ) {
    const lat = Number(latStr ?? 12.9784);
    const lng = Number(lngStr ?? 77.6408);
    return this.queryEligiblePartners({ category, lat, lng, sort });
  }

  @Get('partners/:id')
  getPartner(@Param('id') id: string, @Query('lat') latStr?: string, @Query('lng') lngStr?: string) {
    const partner = this.store.partners.get(id);
    if (!partner || partner.verification_status === 'suspended') {
      throw new BusinessRuleException('UNAVAILABLE', 'No longer available', HttpStatus.NOT_FOUND);
    }
    const lat = Number(latStr ?? 12.9784);
    const lng = Number(lngStr ?? 77.6408);
    const area = partner.service_area;
    const distanceKm = area ? haversineKm(lat, lng, area.lat, area.lng) : 999;
    const withinServiceArea = area ? distanceKm <= area.radius_km : false;

    return {
      partner,
      distance_km: Number(distanceKm.toFixed(1)),
      eta_min: estimateEtaMinutes(distanceKm),
      within_service_area: withinServiceArea,
      book_disabled_reason: withinServiceArea ? null : 'Outside service area', // T-11
    };
  }

  @Get('partners/:id/slots')
  getSlots(@Param('id') id: string, @Query('date') date = '2026-12-15') {
    const partner = this.store.partners.get(id);
    if (!partner) throw new BusinessRuleException('NOT_FOUND', 'Partner not found', HttpStatus.NOT_FOUND);

    // BR-DISC-02: 08:00 to 20:00 minus confirmed orders & 30-min travel buffer
    const bookedHours = new Set<number>();
    for (const o of this.store.orders.values()) {
      if (o.partner_id === id && o.start_at.startsWith(date) && o.status === 'confirmed') {
        const startHour = new Date(o.start_at).getUTCHours();
        for (let h = startHour; h <= startHour + o.hours; h++) {
          bookedHours.add(h);
        }
      }
    }
    const slots = [8, 9, 10, 11, 12, 14, 15, 16, 17].map((h) => ({
      start_time: `${String(h).padStart(2, '0')}:00`,
      available: !bookedHours.has(h),
    }));
    return { date, slots };
  }

  @Get('partners/:id/reviews')
  getPartnerReviews(@Param('id') id: string) {
    return Array.from(this.store.reviews.values()).filter(
      (r) => r.partner_id === id && r.status === 'published'
    );
  }

  @Get('search')
  search(@Query('q') q = '', @Query('lat') latStr?: string, @Query('lng') lngStr?: string) {
    const query = q.trim().toLowerCase();
    const categories = this.listCategories().filter((c) => c.name.toLowerCase().includes(query));
    const partners = this.queryEligiblePartners({
      lat: Number(latStr ?? 12.9784),
      lng: Number(lngStr ?? 77.6408),
    }).filter((p) => p.display_name.toLowerCase().includes(query));
    return { categories, partners };
  }

  @Post('serviceability')
  checkServiceability(@Body() body: { lat: number; lng: number; partner_id: string }) {
    const partner = this.store.partners.get(body.partner_id);
    if (!partner?.service_area) return { serviceable: false, reason: 'Outside service area' };
    const distance = haversineKm(body.lat, body.lng, partner.service_area.lat, partner.service_area.lng);
    const city = Array.from(this.store.cities.values()).find((c) => c.name === partner.service_area!.city);
    const cityLive = city?.is_live ?? false;
    const within = distance <= partner.service_area.radius_km;
    return {
      serviceable: cityLive && within,
      distance_km: Number(distance.toFixed(1)),
      reason: !cityLive ? 'We do not serve this area yet' : !within ? 'Outside service area' : null,
    };
  }

  private queryEligiblePartners(params: { category?: string; lat: number; lng: number; sort?: string }) {
    const results = Array.from(this.store.partners.values())
      .filter((p) => {
        if (p.verification_status !== 'approved') return false;
        if (params.category && !p.category_ids.includes(params.category)) return false;
        if (!p.service_area) return false;
        const dist = haversineKm(params.lat, params.lng, p.service_area.lat, p.service_area.lng);
        return dist <= p.service_area.radius_km;
      })
      .map((p) => {
        const dist = haversineKm(params.lat, params.lng, p.service_area!.lat, p.service_area!.lng);
        const bayesian = computeBayesianRating(p.sum_of_ratings, p.rating_count);
        const score = computeRecommendedScore({
          distanceKm: dist,
          radiusKm: p.service_area!.radius_km,
          bayesianRating: bayesian,
          completionRate: 0.96,
          medianResponseSeconds: p.median_response_seconds,
          isFeatured: p.is_featured,
        });
        return {
          ...p,
          distance_km: Number(dist.toFixed(1)),
          eta_min: estimateEtaMinutes(dist),
          bayesian_rating: bayesian,
          recommended_score: Number(score.toFixed(3)),
        };
      });

    if (params.sort === 'nearest') {
      results.sort((a, b) => a.distance_km - b.distance_km);
    } else if (params.sort === 'rating') {
      results.sort((a, b) => b.bayesian_rating - a.bayesian_rating);
    } else if (params.sort === 'experience') {
      results.sort((a, b) => b.years_exp - a.years_exp);
    } else {
      results.sort((a, b) => b.recommended_score - a.recommended_score);
    }
    return results;
  }
}
