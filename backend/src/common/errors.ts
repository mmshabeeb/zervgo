import {
  ArgumentsHost,
  Catch,
  ExceptionFilter,
  HttpException,
  HttpStatus,
} from '@nestjs/common';
import type { Request, Response } from 'express';
import crypto from 'crypto';

export class BusinessRuleException extends HttpException {
  constructor(
    code: string,
    message: string,
    status: number = HttpStatus.UNPROCESSABLE_ENTITY,
    details: Record<string, unknown> = {}
  ) {
    super({ code, message, details }, status);
  }
}

@Catch()
export class ApiExceptionFilter implements ExceptionFilter {
  catch(exception: unknown, host: ArgumentsHost) {
    const ctx = host.switchToHttp();
    const res = ctx.getResponse<Response>();
    const req = ctx.getRequest<Request & { requestId?: string }>();
    const requestId = req?.requestId ?? crypto.randomUUID();

    if (exception instanceof HttpException) {
      const status = exception.getStatus();
      const raw = exception.getResponse();
      const obj = typeof raw === 'object' && raw !== null ? (raw as Record<string, unknown>) : {};
      const code = typeof obj.code === 'string' ? obj.code : HttpStatus[status] ?? 'ERROR';
      const message =
        typeof obj.message === 'string'
          ? obj.message
          : Array.isArray(obj.message)
          ? obj.message.join(', ')
          : exception.message;
      const details = (obj.details as Record<string, unknown>) ?? {};

      res.status(status).json({
        request_id: requestId,
        error: { code, message, details },
      });
      return;
    }

    const message = exception instanceof Error ? exception.message : 'Internal server error';
    res.status(HttpStatus.INTERNAL_SERVER_ERROR).json({
      request_id: requestId,
      error: { code: 'INTERNAL_ERROR', message, details: {} },
    });
  }
}
