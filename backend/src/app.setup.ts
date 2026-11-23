import { type INestApplication, ValidationPipe } from '@nestjs/common';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import helmet from 'helmet';

/** Global HTTP setup, shared by main.ts and the e2e tests. */
export function configureApp(
  app: INestApplication,
  { docs = true } = {},
): void {
  app.setGlobalPrefix('api/v1');
  app.use(helmet());
  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      forbidNonWhitelisted: true,
      transform: true,
    }),
  );
  app.enableShutdownHooks();

  if (docs) {
    const config = new DocumentBuilder()
      .setTitle('Hesperis API')
      .setDescription(
        'Accounts, profiles and shared astrology content for the Hesperis app.',
      )
      .setVersion('0.1.0')
      .addBearerAuth()
      .build();
    SwaggerModule.setup('docs', app, () =>
      SwaggerModule.createDocument(app, config),
    );
  }
}
