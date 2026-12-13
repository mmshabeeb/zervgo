import { Body, Controller, Get, HttpStatus, Param, Post, Req, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import crypto from 'crypto';
import { AuthClaims, JwtAuthGuard } from '../../common/auth.guard';
import { BusinessRuleException } from '../../common/errors';
import { StoreService } from '../../database/store.service';
import { RealtimeGateway } from '../realtime/realtime.gateway';

@ApiTags('Messaging, Calls & Support')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('v1')
export class CommsController {
  constructor(
    private readonly store: StoreService,
    private readonly realtime: RealtimeGateway
  ) {}

  @Get('conversations')
  listConversations(@Req() req: { user: AuthClaims }) {
    return Array.from(this.store.conversations.values()).filter((c) =>
      c.participants.includes(req.user.sub)
    );
  }

  @Post('conversations/:id/messages')
  sendMessage(@Req() req: { user: AuthClaims }, @Param('id') id: string, @Body() body: { body: string }) {
    const conv = this.store.conversations.get(id);
    if (!conv || !conv.participants.includes(req.user.sub)) {
      throw new BusinessRuleException('NOT_FOUND', 'Conversation not found', HttpStatus.NOT_FOUND);
    }
    if (conv.read_only) {
      throw new BusinessRuleException('CONVERSATION_ARCHIVED', 'Conversation is read-only after 7 days', HttpStatus.CONFLICT);
    }
    const msg = {
      id: `m_${crypto.randomBytes(4).toString('hex')}`,
      sender_id: req.user.sub,
      body: body.body.trim(),
      at: new Date().toISOString(),
    };
    conv.messages.push(msg);
    this.realtime.emitChatMessage(id, msg);
    return msg;
  }

  @Post('calls')
  initiateMaskedCall(@Body() body: { order_id: string }) {
    return { call_id: `call_${crypto.randomBytes(4).toString('hex')}`, order_id: body.order_id, masked: true };
  }

  @Post('tickets')
  createTicket(
    @Req() req: { user: AuthClaims },
    @Body() body: { subject: string; order_id?: string; priority?: 'High' | 'Medium' | 'Low'; message: string }
  ) {
    const id = `T-${1043 + this.store.tickets.size}`;
    const ticket = {
      id,
      requester_id: req.user.sub,
      requester_type: req.user.app === 'partner' ? ('partner' as const) : ('customer' as const),
      order_id: body.order_id,
      subject: body.subject,
      priority: body.priority ?? ('Medium' as const),
      status: 'Open' as const,
      messages: [{ id: `tm_${Date.now()}`, sender: 'requester', body: body.message, at: new Date().toISOString() }],
    };
    this.store.tickets.set(id, ticket);
    return ticket;
  }
}
