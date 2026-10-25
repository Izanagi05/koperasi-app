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
        Schema::table('savings_transactions', function (Blueprint $table) {
            $table->string('status', 30)->default('CONFIRMED')->after('amount'); // PENDING_VERIFIKASI, CONFIRMED, DITOLAK
            $table->string('payment_method', 30)->default('KAS_TUNAI')->after('source'); // TRANSFER_BANK, QRIS, KAS_TUNAI
            $table->text('proof_image_url')->nullable()->after('payment_method');
            $table->timestamp('verified_at')->nullable()->after('proof_image_url');
            $table->foreignId('verified_by_user_id')->nullable()->after('verified_at')->constrained('users')->nullOnDelete();
            $table->text('rejection_reason')->nullable()->after('verified_by_user_id');

            $table->index('status');
        });

        Schema::table('installment_payments', function (Blueprint $table) {
            // Ubah tipe proof_image_url menjadi text agar muat menyimpan base64 / URL panjang
            $table->text('proof_image_url')->nullable()->change();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('savings_transactions', function (Blueprint $table) {
            $table->dropForeign(['verified_by_user_id']);
            $table->dropColumn([
                'status',
                'payment_method',
                'proof_image_url',
                'verified_at',
                'verified_by_user_id',
                'rejection_reason',
            ]);
        });

        Schema::table('installment_payments', function (Blueprint $table) {
            $table->string('proof_image_url', 500)->nullable()->change();
        });
    }
};
