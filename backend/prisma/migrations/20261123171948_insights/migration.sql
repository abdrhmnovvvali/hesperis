-- CreateEnum
CREATE TYPE "InsightKind" AS ENUM ('dream', 'natal', 'compatibility', 'numerology');

-- AlterTable
ALTER TABLE "AdReward" ADD COLUMN     "insightId" UUID;

-- CreateTable
CREATE TABLE "Insight" (
    "id" UUID NOT NULL,
    "userId" UUID NOT NULL,
    "kind" "InsightKind" NOT NULL,
    "subject" TEXT NOT NULL,
    "language" TEXT NOT NULL,
    "unlockedBy" TEXT,
    "unlockedAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "Insight_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "InsightText" (
    "key" TEXT NOT NULL,
    "kind" "InsightKind" NOT NULL,
    "payload" JSONB NOT NULL,
    "generator" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "InsightText_pkey" PRIMARY KEY ("key")
);

-- CreateIndex
CREATE INDEX "Insight_userId_kind_subject_language_idx" ON "Insight"("userId", "kind", "subject", "language");

-- CreateIndex
CREATE INDEX "Insight_userId_kind_createdAt_idx" ON "Insight"("userId", "kind", "createdAt");

-- CreateIndex
CREATE INDEX "AdReward_insightId_idx" ON "AdReward"("insightId");

-- AddForeignKey
ALTER TABLE "AdReward" ADD CONSTRAINT "AdReward_insightId_fkey" FOREIGN KEY ("insightId") REFERENCES "Insight"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Insight" ADD CONSTRAINT "Insight_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;
