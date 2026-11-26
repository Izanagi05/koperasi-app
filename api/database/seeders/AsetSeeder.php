<?php

namespace Database\Seeders;

use Illuminate\Support\Facades\DB;

class AsetSeeder extends BaseModularSeeder
{
    public function run(): void
    {
        // Bersihkan aset & penyusutan dummy (menunggu input inventaris nyata pengurus)
        DB::table('penyusutan_aset')->delete();
        DB::table('inventaris_aset')->delete();
    }
}
