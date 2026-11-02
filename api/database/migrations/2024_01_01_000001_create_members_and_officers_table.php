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
        Schema::create('members', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->unique()->constrained('users')->onDelete('cascade');
            $table->string('member_number', 50)->unique();
            $table->string('full_name');
            $table->char('nik', 16)->unique();
            $table->string('email');
            $table->string('phone', 30);
            $table->text('address');
            $table->string('occupation', 100);
            $table->date('birth_date');
            $table->string('birth_place', 100);
            $table->string('gender', 20)->default('Laki-laki'); // Laki-laki, Perempuan, Lainnya
            $table->string('ktp_image_url', 500)->nullable();
            $table->string('status', 30)->default('PENDING_VERIFICATION'); // PENDING_VERIFICATION, PAYMENT_PENDING, ACTIVE, INACTIVE
            $table->date('registration_date')->useCurrent();
            $table->timestamp('verified_at')->nullable();
            $table->foreignId('verified_by_user_id')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('activated_at')->nullable();
            $table->boolean('simpanan_pokok_paid')->default(false);
            $table->timestamp('simpanan_pokok_paid_at')->nullable();
            $table->string('simpanan_pokok_receipt_number', 50)->nullable();
            $table->decimal('simpanan_pokok_paid_amount', 12, 2)->default(0.00);
            $table->string('simpanan_pokok_status', 30)->default('UNPAID'); // UNPAID, PARTIAL_500K, PAID_FULL
            $table->boolean('is_loan_feature_unlocked')->default(false);
            $table->boolean('is_legacy_member')->default(false);
            $table->timestamps();

            $table->index('status');
            $table->index('nik');
            $table->index('is_loan_feature_unlocked');
        });

        Schema::create('officers', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->unique()->constrained('users')->onDelete('cascade');
            $table->foreignId('member_id')->nullable()->constrained('members')->nullOnDelete();
            $table->string('position_title', 100);
            $table->string('role', 30); // ketua, sekretaris, bendahara, pengawas
            $table->string('role_tag', 100)->default('Pengurus Harian');
            $table->text('duty')->nullable();
            $table->string('sk_number', 100)->nullable();
            $table->integer('term_start_year');
            $table->integer('term_end_year');
            $table->string('badge_color', 50)->default('emerald');
            $table->string('avatar_url', 500)->nullable();
            $table->integer('display_order')->default(0);
            $table->boolean('is_public_displayed')->default(true);
            $table->string('status', 30)->default('ACTIVE'); // ACTIVE, INACTIVE, DEMISIONER
            $table->foreignId('appointed_by_user_id')->nullable()->constrained('users')->nullOnDelete();
            $table->date('appointed_at')->useCurrent();
            $table->text('notes')->nullable();
            $table->timestamps();

            $table->index('role');
            $table->index('status');
            $table->index('display_order');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('officers');
        Schema::dropIfExists('members');
    }
};
