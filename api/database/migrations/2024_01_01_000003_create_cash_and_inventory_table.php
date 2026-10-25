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
        Schema::create('cash_transactions', function (Blueprint $table) {
            $table->id();
            $table->string('reference_number', 50)->unique();
            $table->string('type', 20); // INCOME, EXPENSE
            $table->string('category', 100);
            $table->decimal('amount', 14, 2);
            $table->date('date')->useCurrent();
            $table->text('description');
            $table->string('related_id', 100)->nullable();
            $table->foreignId('recorded_by_user_id')->constrained('users')->onDelete('restrict');
            $table->string('source', 20)->default('KAS_TUNAI'); // KAS_TUNAI, BANK
            $table->string('recipient_or_vendor', 255)->nullable();
            $table->timestamps();

            $table->index('type');
            $table->index('category');
            $table->index('date');
        });

        Schema::create('inventory_items', function (Blueprint $table) {
            $table->id();
            $table->string('item_code', 50)->unique();
            $table->string('name', 255);
            $table->string('category', 50); // ELEKTRONIK, FURNITUR, KENDARAAN, PERLENGKAPAN_KANTOR, LAINNYA
            $table->integer('quantity')->default(1);
            $table->string('unit', 50)->default('Unit');
            $table->string('condition', 30)->default('BAIK'); // BAIK, RUSAK_RINGAN, RUSAK_BERAT, HILANG
            $table->decimal('purchase_price', 14, 2)->default(0.00);
            $table->date('purchase_date');
            $table->string('location', 255);
            $table->string('pic', 255);
            $table->text('notes')->nullable();
            $table->timestamps();

            $table->index('category');
            $table->index('condition');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('inventory_items');
        Schema::dropIfExists('cash_transactions');
    }
};
