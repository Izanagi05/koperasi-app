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
        Schema::create('savings_transactions', function (Blueprint $table) {
            $table->id();
            $table->string('reference_number', 50)->unique();
            $table->foreignId('member_id')->constrained('members')->onDelete('restrict');
            $table->string('type', 20); // POKOK, WAJIB
            $table->decimal('amount', 12, 2);
            $table->string('source', 20)->default('KAS_TUNAI'); // KAS_TUNAI, BANK
            $table->date('transaction_date')->useCurrent();
            $table->text('notes')->nullable();
            $table->foreignId('recorded_by_user_id')->constrained('users')->onDelete('restrict');
            $table->timestamps();

            $table->index('type');
            $table->index('transaction_date');
        });

        Schema::create('loans', function (Blueprint $table) {
            $table->id();
            $table->string('loan_number', 50)->unique();
            $table->foreignId('member_id')->constrained('members')->onDelete('restrict');
            $table->decimal('principal_amount', 12, 2);
            $table->integer('tenor_months')->default(3); // 3, 6, 9, 12
            $table->string('status', 30)->default('SUBMITTED'); // SUBMITTED, REVIEWED, VERIFIED_BENDAHARA, APPROVED_KETUA, ACTIVE, EXTENDED, PAID_OFF, REJECTED, DEFAULTED
            $table->decimal('monthly_installment', 12, 2);
            $table->decimal('remaining_balance', 12, 2);
            $table->decimal('paid_balance', 12, 2)->default(0.00);
            $table->string('fund_source', 20)->default('KAS_TUNAI'); // KAS_TUNAI, BANK
            $table->text('purpose')->nullable();
            $table->foreignId('bendahara_verified_by')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('ketua_approved_by')->nullable()->constrained('users')->nullOnDelete();
            $table->foreignId('disbursed_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();

            $table->index('status');
        });

        Schema::create('loan_periods', function (Blueprint $table) {
            $table->id();
            $table->foreignId('loan_id')->constrained('loans')->onDelete('cascade');
            $table->integer('period_number')->default(1);
            $table->date('start_date');
            $table->date('end_date');
            $table->decimal('admin_fee_amount', 12, 2)->default(30000.00);
            $table->boolean('admin_fee_paid')->default(false);
            $table->timestamp('admin_fee_paid_at')->nullable();
            $table->string('status', 20)->default('ACTIVE'); // ACTIVE, COMPLETED, EXTENDED
            $table->text('notes')->nullable();
            $table->timestamps();

            $table->index('loan_id');
        });

        Schema::create('loan_installments', function (Blueprint $table) {
            $table->id();
            $table->foreignId('loan_id')->constrained('loans')->onDelete('cascade');
            $table->foreignId('period_id')->constrained('loan_periods')->onDelete('cascade');
            $table->integer('month_number');
            $table->date('due_date');
            $table->decimal('amount', 12, 2);
            $table->decimal('paid_amount', 12, 2)->default(0.00);
            $table->timestamp('paid_at')->nullable();
            $table->string('status', 20)->default('UPCOMING'); // UPCOMING, DUE, PAID, OVERDUE
            $table->timestamps();

            $table->index('loan_id');
            $table->index('status');
        });

        Schema::create('installment_payments', function (Blueprint $table) {
            $table->id();
            $table->string('payment_number', 50)->unique();
            $table->foreignId('loan_id')->constrained('loans')->onDelete('restrict');
            $table->foreignId('member_id')->constrained('members')->onDelete('restrict');
            $table->decimal('amount', 12, 2);
            $table->string('method', 20); // QRIS, BANK_TRANSFER, TUNAI
            $table->string('proof_image_url', 500)->nullable();
            $table->string('status', 30)->default('PENDING_VERIFIKASI'); // PENDING_VERIFIKASI, TERVERIFIKASI, DITOLAK
            $table->timestamp('submitted_at')->useCurrent();
            $table->timestamp('verified_at')->nullable();
            $table->foreignId('verified_by_user_id')->nullable()->constrained('users')->nullOnDelete();
            $table->text('rejection_reason')->nullable();
            $table->text('notes')->nullable();
            $table->timestamps();

            $table->index('loan_id');
            $table->index('status');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('installment_payments');
        Schema::dropIfExists('loan_installments');
        Schema::dropIfExists('loan_periods');
        Schema::dropIfExists('loans');
        Schema::dropIfExists('savings_transactions');
    }
};
