<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        // Ubah seluruh kolom gambar menjadi TYPE text agar dapat menampung base64 data URL
        if (Schema::hasTable('members') && Schema::hasColumn('members', 'ktp_image_url')) {
            DB::statement('ALTER TABLE "members" ALTER COLUMN "ktp_image_url" TYPE text');
        }

        if (Schema::hasTable('users') && Schema::hasColumn('users', 'avatar_url')) {
            DB::statement('ALTER TABLE "users" ALTER COLUMN "avatar_url" TYPE text');
        }

        if (Schema::hasTable('officers') && Schema::hasColumn('officers', 'avatar_url')) {
            DB::statement('ALTER TABLE "officers" ALTER COLUMN "avatar_url" TYPE text');
        }

        if (Schema::hasTable('cms_hero') && Schema::hasColumn('cms_hero', 'image_url')) {
            DB::statement('ALTER TABLE "cms_hero" ALTER COLUMN "image_url" TYPE text');
        }

        if (Schema::hasTable('cms_gallery_activities') && Schema::hasColumn('cms_gallery_activities', 'image_url')) {
            DB::statement('ALTER TABLE "cms_gallery_activities" ALTER COLUMN "image_url" TYPE text');
        }

        if (Schema::hasTable('savings_transactions') && Schema::hasColumn('savings_transactions', 'proof_url')) {
            DB::statement('ALTER TABLE "savings_transactions" ALTER COLUMN "proof_url" TYPE text');
        }

        if (Schema::hasTable('installment_payments') && Schema::hasColumn('installment_payments', 'proof_url')) {
            DB::statement('ALTER TABLE "installment_payments" ALTER COLUMN "proof_url" TYPE text');
        }
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        //
    }
};
