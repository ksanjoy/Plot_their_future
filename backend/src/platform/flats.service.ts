import { ConflictException, Injectable, NotFoundException } from '@nestjs/common';
import { slugify } from '../common/utils/format.js';
import { AuditLogModel, FlatAreaModel, FlatModel, WeddingModel, type FlatDoc } from '../models/schemas.js';
import type { FlatStatus } from '../models/types.js';

export interface AreaInput {
  key?: string;
  name: string;
  sft: number;
  description?: string | null;
  icon?: string | null;
  x?: number;
  y?: number;
  w?: number;
  h?: number;
}

export interface FlatInput {
  name: string;
  projectName?: string | null;
  location: string;
  locationLat?: number | null;
  locationLng?: number | null;
  locationMapsUrl?: string | null;
  description?: string | null;
  flatType: string;
  pricePerSft: number;
  brickRatio?: number;
  floorPlanUrl?: string | null;
  photos?: string[];
  amenities?: string[];
  highlights?: string[];
  targetAmount: number;
  minGift?: number;
  areas: AreaInput[];
}

@Injectable()
export class FlatsService {
  private view(
    flat: FlatDoc,
    areas: { id: string; key: string; name: string; sft: number; description: string | null; icon: string | null; sortOrder: number; x: number; y: number; w: number; h: number }[],
    reservedWedding?: { id: string; slug: string; brideName: string; groomName: string; city?: string | null; approvalStatus?: string } | null,
  ) {
    return {
      id: flat.id,
      name: flat.name,
      projectName: flat.projectName,
      location: flat.location,
      locationLat: flat.locationLat ?? null,
      locationLng: flat.locationLng ?? null,
      locationMapsUrl: flat.locationMapsUrl ?? null,
      description: flat.description,
      flatType: flat.flatType,
      totalSft: flat.totalSft,
      pricePerSftPaise: flat.pricePerSftPaise,
      brickRatio: flat.brickRatio,
      floorPlanUrl: flat.floorPlanUrl,
      photos: flat.photos,
      amenities: flat.amenities,
      highlights: flat.highlights,
      totalPricePaise: flat.totalPricePaise,
      targetAmountPaise: flat.targetAmountPaise,
      minGiftPaise: flat.minGiftPaise,
      status: flat.status,
      reservedWeddingId: flat.reservedWeddingId,
      reservedWedding: reservedWedding ?? null,
      areas,
      createdAt: flat.createdAt,
      updatedAt: flat.updatedAt,
    };
  }

  private async withAreas(flat: FlatDoc) {
    const [areas, wedding] = await Promise.all([
      FlatAreaModel.find({ flatId: flat._id }).sort({ sortOrder: 1 }),
      flat.reservedWeddingId
        ? WeddingModel.findById(flat.reservedWeddingId).select('slug brideName groomName city approvalStatus')
        : null,
    ]);
    return this.view(
      flat,
      areas.map((area) => ({
        id: area.id,
        key: area.key,
        name: area.name,
        sft: area.sft,
        description: area.description,
        icon: area.icon,
        sortOrder: area.sortOrder,
        x: area.x,
        y: area.y,
        w: area.w,
        h: area.h,
      })),
      wedding
        ? {
            id: wedding.id,
            slug: wedding.slug,
            brideName: wedding.brideName,
            groomName: wedding.groomName,
            city: wedding.city,
            approvalStatus: wedding.approvalStatus,
          }
        : null,
    );
  }

  async list(status?: FlatStatus) {
    const rows = await FlatModel.find(status ? { status } : {}).sort({ createdAt: -1 }).limit(200);
    return Promise.all(rows.map((flat) => this.withAreas(flat)));
  }

  async available() {
    const list = await this.list('AVAILABLE');
    if (list.length > 0) return list;

    // Auto-create default starter flats if database has none
    const count = await FlatModel.countDocuments();
    if (count === 0) {
      await this.create('system', {
        name: 'Prestige High Fields (Tower B - 1402)',
        projectName: 'Prestige High Fields',
        location: 'Financial District, Hyderabad',
        description: 'Stunning 3 BHK corner apartment with modern layout and city views.',
        flatType: '3 BHK',
        pricePerSft: 4500,
        targetAmount: 4500 * 1250,
        minGift: 1500,
        brickRatio: 10,
        amenities: ['Clubhouse', 'Swimming Pool', 'Gymnasium'],
        highlights: ['Vastu Compliant', 'Corner Unit'],
        areas: [
          { key: 'living_room', name: 'Living & Dining', sft: 420, icon: 'weekend', description: 'Grand living room' },
          { key: 'master_bedroom', name: 'Master Suite', sft: 280, icon: 'king_bed', description: 'Master bedroom' },
          { key: 'bedroom_2', name: 'Guest Bedroom', sft: 220, icon: 'single_bed', description: 'Sunlit bedroom' },
          { key: 'kitchen', name: 'Kitchen & Utility', sft: 180, icon: 'kitchen', description: 'Modular kitchen' },
          { key: 'balcony', name: 'Sky Balcony', sft: 150, icon: 'balcony', description: 'Sitout balcony' },
        ],
      });
      await this.create('system', {
        name: 'My Home Bhooja (Block C - 804)',
        projectName: 'My Home Bhooja',
        location: 'HITEC City, Madhapur, Hyderabad',
        description: 'Premium 2.5 BHK home crafted for modern couples with open floor plan.',
        flatType: '2.5 BHK',
        pricePerSft: 5200,
        targetAmount: 5200 * 1050,
        minGift: 1500,
        brickRatio: 10,
        amenities: ['Sky Lounge', 'Infinity Pool', 'Jogging Track'],
        highlights: ['Smart Home Automation', 'Park Facing'],
        areas: [
          { key: 'living_room', name: 'Living Room', sft: 380, icon: 'weekend', description: 'Central lounge' },
          { key: 'master_bedroom', name: 'Master Bedroom', sft: 260, icon: 'king_bed', description: 'Master suite' },
          { key: 'bedroom_2', name: 'Study / Guest', sft: 200, icon: 'single_bed', description: 'Guest room' },
          { key: 'kitchen', name: 'Kitchen & Pantry', sft: 130, icon: 'kitchen', description: 'Modern kitchen' },
          { key: 'balcony', name: 'Verandah', sft: 80, icon: 'balcony', description: 'Evening sitout' },
        ],
      });
      return this.list('AVAILABLE');
    }
    return list;
  }

  async get(id: string) {
    const flat = await FlatModel.findById(id);
    if (!flat || flat.status === 'ARCHIVED') throw new NotFoundException('Flat not found');
    return this.withAreas(flat);
  }

  async create(actorId: string, input: FlatInput) {
    const totalSft = input.areas.reduce((sum, area) => sum + area.sft, 0);
    const pricePerSftPaise = input.pricePerSft * 100;
    const flat = await FlatModel.create({
      name: input.name,
      projectName: input.projectName ?? null,
      location: input.location,
      locationLat: input.locationLat ?? null,
      locationLng: input.locationLng ?? null,
      locationMapsUrl: input.locationMapsUrl ?? null,
      description: input.description ?? null,
      flatType: input.flatType,
      totalSft,
      pricePerSftPaise,
      brickRatio: input.brickRatio ?? 10,
      floorPlanUrl: input.floorPlanUrl || null,
      photos: input.photos ?? [],
      amenities: input.amenities ?? [],
      highlights: input.highlights ?? [],
      totalPricePaise: totalSft * pricePerSftPaise,
      targetAmountPaise: Math.round(input.targetAmount * 100),
      minGiftPaise: Math.round((input.minGift ?? 0) * 100),
      status: 'AVAILABLE',
    });
    await this.replaceAreas(flat.id, input.areas);
    await AuditLogModel.create({ actorId, action: 'flat.create', entityType: 'flat', entityId: flat.id, meta: { name: flat.name } });
    return this.withAreas(flat);
  }

  async update(actorId: string, id: string, input: Partial<FlatInput> & { status?: FlatStatus }) {
    const flat = await FlatModel.findById(id);
    if (!flat) throw new NotFoundException('Flat not found');
    if (flat.status === 'RESERVED' && input.areas) {
      throw new ConflictException({ code: 'FLAT_RESERVED', message: 'A reserved flat layout cannot be edited' });
    }
    const areas = input.areas;
    const totalSft = areas ? areas.reduce((sum, area) => sum + area.sft, 0) : flat.totalSft;
    const pricePerSftPaise = input.pricePerSft !== undefined ? input.pricePerSft * 100 : flat.pricePerSftPaise;
    const patch: Record<string, unknown> = {
      totalSft,
      pricePerSftPaise,
      totalPricePaise: totalSft * pricePerSftPaise,
    };
    if (input.name !== undefined) patch.name = input.name;
    if (input.projectName !== undefined) patch.projectName = input.projectName;
    if (input.location !== undefined) patch.location = input.location;
    if (input.description !== undefined) patch.description = input.description;
    if (input.flatType !== undefined) patch.flatType = input.flatType;
    if (input.brickRatio !== undefined) patch.brickRatio = input.brickRatio;
    if (input.floorPlanUrl !== undefined) patch.floorPlanUrl = input.floorPlanUrl || null;
    if (input.photos !== undefined) patch.photos = input.photos;
    if (input.amenities !== undefined) patch.amenities = input.amenities;
    if (input.highlights !== undefined) patch.highlights = input.highlights;
    if (input.targetAmount !== undefined) patch.targetAmountPaise = Math.round(input.targetAmount * 100);
    if (input.minGift !== undefined) patch.minGiftPaise = Math.round(input.minGift * 100);
    if (input.status !== undefined) patch.status = input.status;
    const updated = await FlatModel.findByIdAndUpdate(id, { $set: patch }, { new: true });
    if (!updated) throw new NotFoundException('Flat not found');
    if (areas) await this.replaceAreas(updated.id, areas);
    await AuditLogModel.create({ actorId, action: 'flat.update', entityType: 'flat', entityId: id, meta: { status: updated.status } });
    return this.withAreas(updated);
  }

  async archive(actorId: string, id: string) {
    const flat = await FlatModel.findById(id);
    if (!flat) throw new NotFoundException('Flat not found');
    if (flat.status === 'RESERVED') throw new ConflictException({ code: 'FLAT_RESERVED', message: 'Release the wedding before archiving this flat' });
    const updated = await FlatModel.findByIdAndUpdate(id, { $set: { status: 'ARCHIVED' } }, { new: true });
    if (!updated) throw new NotFoundException('Flat not found');
    await AuditLogModel.create({ actorId, action: 'flat.archive', entityType: 'flat', entityId: id, meta: {} });
    return this.withAreas(updated);
  }

  async releaseFlat(actorId: string, id: string) {
    const flat = await FlatModel.findByIdAndUpdate(
      id,
      { $set: { status: 'AVAILABLE', reservedWeddingId: null } },
      { new: true },
    );
    if (!flat) throw new NotFoundException('Flat not found');
    await AuditLogModel.create({ actorId, action: 'flat.release', entityType: 'flat', entityId: id, meta: {} });
    return this.withAreas(flat);
  }

  async deleteFlat(actorId: string, id: string) {
    const flat = await FlatModel.findById(id);
    if (!flat) throw new NotFoundException('Flat not found');
    await WeddingModel.updateMany(
      { flatId: flat._id },
      { $set: { flatId: null } },
    );
    await FlatAreaModel.deleteMany({ flatId: flat._id });
    await FlatModel.deleteOne({ _id: flat._id });
    await AuditLogModel.create({ actorId, action: 'flat.delete', entityType: 'flat', entityId: id, meta: { name: flat.name } });
    return { success: true, id };
  }

  private async replaceAreas(flatId: string, areas: AreaInput[]) {
    await FlatAreaModel.deleteMany({ flatId });
    const used = new Set<string>();
    const docs = areas.map((area, sortOrder) => {
      let key = (area.key ? slugify(area.key) : slugify(area.name)).replace(/-/g, '_').slice(0, 40);
      if (key.length < 2) key = `area_${sortOrder + 1}`;
      while (used.has(key)) key = `${key}_${sortOrder + 1}`.slice(0, 40);
      used.add(key);
      return {
        flatId,
        key,
        name: area.name,
        sft: area.sft,
        description: area.description ?? null,
        icon: area.icon ?? null,
        sortOrder,
        x: area.x ?? 0,
        y: area.y ?? sortOrder * 12,
        w: area.w ?? 30,
        h: area.h ?? 10,
      };
    });
    await FlatAreaModel.insertMany(docs);
  }
}
