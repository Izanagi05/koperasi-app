<?php

namespace App\Models\Sistem;

use App\Models\User;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class NotifikasiSiaran extends Model
{
    protected $table = 'notifikasi_siaran';
    protected $primaryKey = 'id_notifikasi';

    protected $fillable = [
        'judul',
        'isi',
        'kategori',
        'ikon',
        'dibuat_oleh',
        'aktif',
    ];

    protected $casts = [
        'aktif' => 'boolean',
    ];

    public function pembuat(): BelongsTo
    {
        return $this->belongsTo(User::class, 'dibuat_oleh', 'id');
    }
}
