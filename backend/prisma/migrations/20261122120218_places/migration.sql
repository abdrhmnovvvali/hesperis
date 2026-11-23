-- CreateTable
CREATE TABLE "Place" (
    "id" INTEGER NOT NULL,
    "name" TEXT NOT NULL,
    "aliases" TEXT[],
    "search" TEXT NOT NULL,
    "country" CHAR(2) NOT NULL,
    "admin1" TEXT,
    "latitude" DOUBLE PRECISION NOT NULL,
    "longitude" DOUBLE PRECISION NOT NULL,
    "timezone" TEXT NOT NULL,
    "population" INTEGER NOT NULL,

    CONSTRAINT "Place_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "Place_population_idx" ON "Place"("population" DESC);

-- Trigram index so `search LIKE '%|baki%'` stays fast over ~170k rows.
CREATE EXTENSION IF NOT EXISTS pg_trgm;
CREATE INDEX "Place_search_trgm_idx" ON "Place" USING gin ("search" gin_trgm_ops);
