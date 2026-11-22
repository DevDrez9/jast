-- Restaura el minimo de seguidores a 50.
UPDATE "AppSetting" SET "value" = '50'::jsonb, "updatedAt" = CURRENT_TIMESTAMP WHERE "key" = 'lives.minFollowers';
