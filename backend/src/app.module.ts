import { Controller, Get, Module } from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { StoreService } from './database/store.service';
import { AdminController } from './modules/admin/admin.controller';
import { AuthController } from './modules/auth/auth.controller';
import { AuthService } from './modules/auth/auth.service';
import { CommsController } from './modules/comms/comms.controller';
import { DiscoveryController } from './modules/discovery/discovery.controller';
import { OrdersController } from './modules/orders/orders.controller';
import { OrdersService } from './modules/orders/orders.service';
import { PartnersController } from './modules/partners/partners.controller';
import { RealtimeGateway } from './modules/realtime/realtime.gateway';
import { UsersController } from './modules/users/users.controller';
import { SchedulerService } from './modules/workers/scheduler.service';

@ApiTags('Health')
@Controller()
class HealthController {
  constructor(private readonly store: StoreService) {}

  @Get('health')
  getHealth() {
    return {
      status: 'ok',
      service: 'zervgo-backend',
      driver: this.store.mode,
      timestamp: new Date().toISOString(),
    };
  }
}

@Module({
  controllers: [
    HealthController,
    AuthController,
    UsersController,
    PartnersController,
    DiscoveryController,
    OrdersController,
    CommsController,
    AdminController,
  ],
  providers: [StoreService, AuthService, OrdersService, SchedulerService, RealtimeGateway],
  exports: [StoreService, AuthService, OrdersService, SchedulerService],
})
export class AppModule {}
