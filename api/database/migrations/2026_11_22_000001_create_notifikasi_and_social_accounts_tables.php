<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (!Schema::hasTable('notifikasi_siaran')) {
            Schema::create('notifikasi_siaran', function (Blueprint $table) {
                $table->id('id_notifikasi');
                $table->string('judul', 200);
                $table->text('isi');
                $table->string('kategori', 50)->default('INFO & PROMO');
                $table->string('ikon', 50)->default('campaign');
                $table->unsignedBigInteger('dibuat_oleh')->nullable();
                $table->boolean('aktif')->default(true);
                $table->timestamps();

                $table->foreign('dibuat_oleh')
                    ->references('id')
                    ->on('users')
                    ->nullOnDelete();
            });
        }

        if (!Schema::hasTable('user_social_accounts')) {
            Schema::create('user_social_accounts', function (Blueprint $table) {
                $table->id();
                $table->unsignedBigInteger('user_id');
                $table->string('provider', 30);
                $table->string('provider_email', 255);
                $table->string('provider_name', 255)->nullable();
                $table->string('provider_id', 255)->nullable();
                $table->text('avatar_url')->nullable();
                $table->timestamps();

                $table->foreign('user_id')
                    ->references('id')
                    ->on('users')
                    ->cascadeOnDelete();

                $table->unique(['user_id', 'provider'], 'uniq_user_social_provider');
                $table->unique(['provider', 'provider_email'], 'uniq_social_provider_email');
            });
        }

        if (DB::getDriverName() === 'pgsql') {
            foreach ([
                ['notifikasi_siaran', 'id_notifikasi'],
                ['user_social_accounts', 'id'],
            ] as [$table, $column]) {
                $seq = DB::selectOne("SELECT pg_get_serial_sequence('\"{$table}\"', '{$column}') AS seq")->seq ?? null;
                if ($seq) {
                    DB::statement("SELECT setval('{$seq}', COALESCE((SELECT MAX(\"{$column}\") FROM \"{$table}\"), 1), EXISTS (SELECT 1 FROM \"{$table}\"))");
                }
            }
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('user_social_accounts');
        Schema::dropIfExists('notifikasi_siaran');
    }
};
