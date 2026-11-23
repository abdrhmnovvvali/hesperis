-- CreateTable
CREATE TABLE "TarotReading" (
    "id" UUID NOT NULL,
    "userId" UUID NOT NULL,
    "spread" TEXT NOT NULL,
    "cards" JSONB NOT NULL,
    "question" TEXT,
    "language" TEXT NOT NULL,
    "unlockedBy" TEXT,
    "unlockedAt" TIMESTAMP(3),
    "deep" JSONB,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "TarotReading_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "AdReward" (
    "id" UUID NOT NULL,
    "userId" UUID NOT NULL,
    "readingId" UUID,
    "transactionId" TEXT NOT NULL,
    "source" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "AdReward_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "TarotReading_userId_createdAt_idx" ON "TarotReading"("userId", "createdAt");

-- CreateIndex
CREATE UNIQUE INDEX "AdReward_transactionId_key" ON "AdReward"("transactionId");

-- CreateIndex
CREATE INDEX "AdReward_readingId_idx" ON "AdReward"("readingId");

-- AddForeignKey
ALTER TABLE "TarotReading" ADD CONSTRAINT "TarotReading_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "AdReward" ADD CONSTRAINT "AdReward_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "AdReward" ADD CONSTRAINT "AdReward_readingId_fkey" FOREIGN KEY ("readingId") REFERENCES "TarotReading"("id") ON DELETE SET NULL ON UPDATE CASCADE;
