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
        Schema::create('user_social_accounts', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained('users')->onDelete('cascade');
            $table->string('provider', 32); // google, apple, facebook
            $table->string('provider_id', 191)->nullable();
            $table->string('provider_email', 191);
            $table->string('provider_name', 191)->nullable();
            $table->text('avatar_url')->nullable();
            $table->timestamps();

            // Satu user hanya memiliki 1 tautan per provider (misal 1 Google, 1 Apple)
            $table->unique(['user_id', 'provider']);
            // Satu email provider hanya boleh tertaut ke 1 akun Koperasi (SSO Unik)
            $table->unique(['provider', 'provider_email']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('user_social_accounts');
    }
};

