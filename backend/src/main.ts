import 'reflect-metadata';
import { NestFactory } from '@nestjs/core';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import type { NextFunction, Request, Response } from 'express';
import crypto from 'crypto';
import { AppModule } from './app.module';
import { ApiExceptionFilter } from './common/errors';

async function bootstrap() {
  const app = await NestFactory.create(AppModule);
  app.enableCors({ origin: true, credentials: true });

  // Attach request_id to every request (Platform Workflows Section 18)
  app.use((req: Request & { requestId?: string }, res: Response, next: NextFunction) => {
    const id = (req.headers['x-request-id'] as string) ?? crypto.randomUUID();
    req.requestId = id;
    res.setHeader('X-Request-Id', id);
    next();
  });

  app.useGlobalFilters(new ApiExceptionFilter());

  const config = new DocumentBuilder()
    .setTitle('ZervGo Platform API')
    .setDescription('Unified REST API (/v1 & /admin/v1) for Customer App, Partner App, and Admin Panel')
    .setVersion('1.0.0')
    .addBearerAuth()
    .build();
  const document = SwaggerModule.createDocument(app, config);
  SwaggerModule.setup('docs', app, document);

  const port = Number(process.env.PORT ?? 3000);
  await app.listen(port);
  console.log(`ZervGo Backend listening on http://localhost:${port} (Swagger: /docs)`);
}

bootstrap();
