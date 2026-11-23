import { Controller, Get, Query } from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiPropertyOptional,
  ApiProperty,
  ApiTags,
} from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  Length,
  Max,
  Min,
} from 'class-validator';
import { LANGUAGES, type Language } from '../users/dto/profile.dto.js';
import { type PlaceResult, PlacesService } from './places.service.js';

export class PlaceSearchQueryDto {
  @ApiProperty({
    example: 'Bakı',
    description: 'At least 2 letters; any language',
  })
  @IsString()
  @Length(2, 60)
  q: string;

  @ApiPropertyOptional({
    enum: LANGUAGES,
    default: 'az',
    description: 'Language for country names',
  })
  @IsOptional()
  @IsIn(LANGUAGES)
  lang: Language = 'az';

  @ApiPropertyOptional({ default: 8, minimum: 1, maximum: 20 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(20)
  limit = 8;
}

@ApiTags('places')
@ApiBearerAuth()
@Controller('places')
export class PlacesController {
  constructor(private readonly places: PlacesService) {}

  /** Birth-place autocomplete with coordinates and IANA time zone. */
  @Get('search')
  search(@Query() query: PlaceSearchQueryDto): Promise<PlaceResult[]> {
    return this.places.search(query.q, query.lang, query.limit);
  }
}
