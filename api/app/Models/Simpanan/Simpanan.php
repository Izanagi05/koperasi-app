<?php

namespace App\Models\Simpanan;

use App\Models\Keanggotaan\Anggota;
use App\Models\Simpanan\JenisSimpanan;
use App\Models\Simpanan\TransaksiSimpanan;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

class Simpanan extends Model
{
    protected $table = 'simpanan';
    protected $primaryKey = 'id_simpanan';

    protected $fillable = [
        'id_anggota',
        'id_jenis_simpanan',
        'nomor_rekening_simpanan',
        'target_simpanan',
        'tanggal_dibuka',
        'status'
    ];

    protected $casts = [
        'target_simpanan' => 'decimal:2',
        'tanggal_dibuka' => 'date',
    ];

    protected $appends = ['saldo'];

    public function getSaldoAttribute(): float
    {
        if ($this->relationLoaded('transaksi')) {
            $setor = (float) $this->transaksi->where('jenis_transaksi', 'setor')->whereIn('status', ['diterima', 'confirmed', 'terverifikasi'])->sum('nominal');
            $tarik = (float) $this->transaksi->where('jenis_transaksi', 'tarik')->whereIn('status', ['diterima', 'confirmed', 'terverifikasi'])->sum('nominal');
            return max(0.0, round($setor - $tarik, 2));
        }
        return (float) $this->transaksi()
            ->whereIn('status', ['diterima', 'confirmed', 'terverifikasi'])
            ->selectRaw("COALESCE(SUM(CASE WHEN jenis_transaksi = 'setor' THEN nominal ELSE -nominal END), 0) as total")
            ->value('total');
    }

    // Relationships

    public function anggota(): BelongsTo
    {
        return $this->belongsTo(\App\Models\Keanggotaan\Anggota::class, 'id_anggota', 'id_anggota');
    }

    public function jenisSimpanan(): BelongsTo
    {
        return $this->belongsTo(\App\Models\Simpanan\JenisSimpanan::class, 'id_jenis_simpanan', 'id_jenis_simpanan');
    }

    public function transaksi(): HasMany
    {
        return $this->hasMany(\App\Models\Simpanan\TransaksiSimpanan::class, 'id_simpanan', 'id_simpanan');
    }
}
