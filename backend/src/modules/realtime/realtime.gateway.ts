import { WebSocketGateway, WebSocketServer, SubscribeMessage, MessageBody, ConnectedSocket } from '@nestjs/websockets';
import type { Server, Socket } from 'socket.io';

@WebSocketGateway({ cors: { origin: '*' } })
export class RealtimeGateway {
  @WebSocketServer()
  server?: Server;

  @SubscribeMessage('join')
  handleJoin(@MessageBody() room: string, @ConnectedSocket() client: Socket) {
    client.join(room);
    return { joined: room };
  }

  emitOrderStage(orderId: string, customerId: string, partnerId: string | null, payload: Record<string, unknown>) {
    this.server?.to(`order:${orderId}`).emit('order.stage_changed', payload);
    this.server?.to(`customer:${customerId}`).emit('order.stage_changed', payload);
    if (partnerId) {
      this.server?.to(`partner:${partnerId}`).emit('order.stage_changed', payload);
    }
  }

  emitPartnerRequest(partnerId: string, payload: Record<string, unknown>) {
    this.server?.to(`partner:${partnerId}`).emit('partner.request', payload);
  }

  emitChatMessage(conversationId: string, payload: Record<string, unknown>) {
    this.server?.to(`conversation:${conversationId}`).emit('chat.message', payload);
  }
}
