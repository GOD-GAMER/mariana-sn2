import { z } from "zod";

export const CategorySchema = z.object({
  id: z.string().regex(/^[a-z0-9_-]+$/),
  label: z.string().min(1),
});

export const ThunderstoreRefSchema = z.object({
  namespace: z.string().regex(/^[A-Za-z0-9_]+$/),
  package:   z.string().regex(/^[A-Za-z0-9_]+$/),
  url:       z.string().url(),
});

export const ModEntrySchema = z.object({
  id: z.string().regex(/^[a-z0-9_-]+$/),
  name: z.string().min(1),
  author: z.string().min(1),
  category: z.string(),
  channel: z.enum(["stable", "beta"]).optional(),
  tags: z.array(z.string()).optional(),
  description: z.string().min(1).max(280),
  long_description_md: z.string().nullable().optional(),
  thunderstore: ThunderstoreRefSchema,
  icon_url: z.string().url().nullable().optional(),
  screenshots: z.array(z.string().url()).optional(),
  version_pinned: z.string().nullable().optional(),
  mariana_min_version: z.string(),
  sn2_min_build: z.number().int().nullable().optional(),
  dependencies: z
    .array(z.string().regex(/^[A-Za-z0-9_]+-[A-Za-z0-9_]+-\d+\.\d+\.\d+/))
    .optional(),
  recommended: z.boolean().optional(),
  added: z.string(),
});

export const RegistryFileSchema = z.object({
  $schema: z.string().optional(),
  version: z.literal(1),
  updated: z.string(),
  channels: z.record(z.string()).optional(),
  categories: z.array(CategorySchema),
  mods: z.array(ModEntrySchema),
});

export type RegistryFileParsed = z.infer<typeof RegistryFileSchema>;
