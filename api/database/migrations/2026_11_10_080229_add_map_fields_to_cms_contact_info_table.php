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
        Schema::table('cms_contact_info', function (Blueprint $table) {
            $table->decimal('latitude', 10, 7)->nullable();
            $table->decimal('longitude', 10, 7)->nullable();
            $table->integer('zoom')->default(16);
            $table->string('map_title', 255)->nullable();
            $table->text('map_address')->nullable();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('cms_contact_info', function (Blueprint $table) {
            $table->dropColumn(['latitude', 'longitude', 'zoom', 'map_title', 'map_address']);
        });
    }
};
