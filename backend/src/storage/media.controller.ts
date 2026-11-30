import { BadRequestException, Controller, Get, Param, Post, Res, UploadedFile, UseInterceptors } from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { ApiBearerAuth, ApiConsumes, ApiTags } from '@nestjs/swagger';
import type { Response } from 'express';
import { z } from 'zod';
import { CurrentUser, Public, type AuthUser } from '../common/auth.js';
import type { UploadedFileData } from '../common/upload.js';
import { StorageService } from './storage.service.js';

const ALLOWED_MIMES: Record<'card' | 'cover' | 'video' | 'ceremony', string[]> = {
  card: ['image/jpeg', 'image/png', 'image/webp', 'application/pdf'],
  cover: ['image/jpeg', 'image/png', 'image/webp'],
  ceremony: ['image/jpeg', 'image/png', 'image/webp'],
  video: ['video/mp4', 'video/webm', 'video/quicktime'],
};

function normalizeFileMime(file: UploadedFileData): string {
  const ext = file.originalname.split('.').pop()?.toLowerCase() ?? '';
  const mime = file.mimetype.toLowerCase();
  if (['jpg', 'jpeg'].includes(ext) || ['image/jpg', 'image/pjpeg', 'image/jfif'].includes(mime)) {
    return 'image/jpeg';
  }
  if (ext === 'png' || mime === 'image/x-png') {
    return 'image/png';
  }
  if (ext === 'webp') {
    return 'image/webp';
  }
  if (ext === 'pdf' || ['application/x-pdf', 'application/acrobat', 'text/pdf'].includes(mime)) {
    return 'application/pdf';
  }
  if (ext === 'mp4') return 'video/mp4';
  if (ext === 'webm') return 'video/webm';
  if (['mov', 'quicktime'].includes(ext) || mime === 'video/quicktime') return 'video/quicktime';
  return mime;
}

@ApiTags('media')
@Controller('media')
export class MediaController {
  constructor(private readonly storage: StorageService) {}

  @ApiBearerAuth()
  @Post('upload/:kind')
  @ApiConsumes('multipart/form-data')
  @UseInterceptors(FileInterceptor('file', { limits: { fileSize: 50 * 1024 * 1024 } }))
  async upload(
    @CurrentUser() user: AuthUser,
    @Param('kind', { schema: z.enum(['card', 'cover', 'video', 'ceremony']) }) kind: 'card' | 'cover' | 'video' | 'ceremony',
    @UploadedFile() file?: UploadedFileData,
  ) {
    if (!file) throw new BadRequestException('Attach a file in the "file" field');
    const mime = normalizeFileMime(file);
    if (!ALLOWED_MIMES[kind].includes(mime)) {
      throw new BadRequestException(`Unsupported file type ${file.mimetype || 'unknown'} for ${kind}`);
    }
    const { key, url } = await this.storage.put(`reg-${user.id.slice(-6)}-${kind}`, file.buffer, mime);
    return { key, url, contentType: mime, size: file.size, originalName: file.originalname };
  }

  @Public()
  @Get(':key')
  async get(@Param('key') key: string, @Res() res: Response) {
    const file = await this.storage.readLocal(key);
    res.setHeader('Content-Type', file.contentType);
    res.setHeader('Cache-Control', 'public, max-age=31536000, immutable');
    res.setHeader('X-Content-Type-Options', 'nosniff');
    res.send(file.body);
  }
}
