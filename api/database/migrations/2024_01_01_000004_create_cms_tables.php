<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        // 1. Branding (Logo navbar & identitas situs)
        Schema::create('cms_branding', function (Blueprint $table) {
            $table->id();
            $table->string('logo_url', 500)->default('/assets/logo.png');
            $table->string('site_title', 255)->default('Koperasi Buruh Migran');
            $table->string('tagline', 255)->default('Peduli Buruh Migran Indramayu');
            $table->string('favicon_url', 500)->nullable();
            $table->foreignId('updated_by_user_id')->constrained('users')->onDelete('restrict');
            $table->timestamps();
        });

        // 2. Hero Section
        Schema::create('cms_hero', function (Blueprint $table) {
            $table->id();
            $table->string('badge', 100);
            $table->string('title_line1', 255);
            $table->string('title_highlight', 255);
            $table->string('title_line2', 255);
            $table->text('description');
            $table->string('cta_text', 100)->default('Ajukan Pinjaman');
            $table->string('image_url', 500);
            $table->string('member_count_badge', 100)->default('500+ Anggota Aktif');
            $table->string('tagline_badge', 100)->default('Berizin Kemenkop UKM');
            $table->boolean('is_active')->default(true);
            $table->foreignId('updated_by_user_id')->constrained('users')->onDelete('restrict');
            $table->timestamps();
        });

        // 3. Section Tentang (Profil, Legalitas, Foto Tim, & Visi)
        Schema::create('cms_about', function (Blueprint $table) {
            $table->id();
            $table->string('badge', 100)->default('Tentang Kami');
            $table->string('headline', 255);
            $table->text('description');
            $table->string('image_url', 500);
            $table->string('image_caption', 255);
            $table->string('legal_number', 150);
            $table->string('legal_date', 100);
            $table->string('jurisdiction', 150);
            $table->string('foundation_principle', 150);
            $table->text('vision');
            $table->boolean('is_active')->default(true);
            $table->foreignId('updated_by_user_id')->constrained('users')->onDelete('restrict');
            $table->timestamps();
        });

        // 4. Daftar Butir Misi Dinamis
        Schema::create('cms_about_missions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('about_id')->constrained('cms_about')->onDelete('cascade');
            $table->integer('mission_order')->default(1);
            $table->string('num_label', 10)->default('01');
            $table->string('title', 255);
            $table->text('description');
            $table->string('tag', 100);
            $table->boolean('is_active')->default(true);
            $table->timestamps();

            $table->index('about_id');
            $table->index('mission_order');
        });

        // 5. Section Layanan
        Schema::create('cms_services', function (Blueprint $table) {
            $table->id();
            $table->string('code', 50)->unique();
            $table->string('tag', 100);
            $table->string('title', 255);
            $table->text('description');
            $table->json('points')->nullable();
            $table->string('footer_note', 255);
            $table->integer('order_index')->default(0);
            $table->boolean('is_active')->default(true);
            $table->foreignId('updated_by_user_id')->constrained('users')->onDelete('restrict');
            $table->timestamps();

            $table->index('order_index');
            $table->index('is_active');
        });

        // 6. Galeri Aktivitas Universal
        Schema::create('cms_gallery_activities', function (Blueprint $table) {
            $table->id();
            $table->string('title', 255);
            $table->string('category', 50)->default('UNIVERSAL');
            $table->string('date', 100);
            $table->string('location', 255)->nullable();
            $table->string('image_url', 500);
            $table->text('description')->nullable();
            $table->boolean('is_featured')->default(false);
            $table->integer('order_index')->default(0);
            $table->boolean('is_active')->default(true);
            $table->foreignId('created_by_user_id')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();

            $table->index('is_featured');
            $table->index('order_index');
        });

        // 7. Informasi Kontak
        Schema::create('cms_contact_info', function (Blueprint $table) {
            $table->id();
            $table->text('address');
            $table->string('phone', 50);
            $table->string('whatsapp', 50);
            $table->string('email', 100);
            $table->string('operating_hours', 150);
            $table->text('google_maps_url')->nullable();
            $table->boolean('is_active')->default(true);
            $table->foreignId('updated_by_user_id')->constrained('users')->onDelete('restrict');
            $table->timestamps();
        });

        // 8. FAQ Publik
        Schema::create('cms_faqs', function (Blueprint $table) {
            $table->id();
            $table->text('question');
            $table->text('answer');
            $table->integer('order_index')->default(0);
            $table->boolean('is_active')->default(true);
            $table->timestamps();

            $table->index('order_index');
        });

        // 9. Snapshot Contents (Cache / Fast Hydration)
        Schema::create('cms_contents', function (Blueprint $table) {
            $table->id();
            $table->string('section_key', 50)->unique();
            $table->json('content_payload');
            $table->foreignId('updated_by_user_id')->constrained('users')->onDelete('restrict');
            $table->timestamps();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('cms_contents');
        Schema::dropIfExists('cms_faqs');
        Schema::dropIfExists('cms_contact_info');
        Schema::dropIfExists('cms_gallery_activities');
        Schema::dropIfExists('cms_services');
        Schema::dropIfExists('cms_about_missions');
        Schema::dropIfExists('cms_about');
        Schema::dropIfExists('cms_hero');
        Schema::dropIfExists('cms_branding');
    }
};
