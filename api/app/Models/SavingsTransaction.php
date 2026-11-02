<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class SavingsTransaction extends Model
{
    use HasFactory;

    protected $table = 'savings_transactions';

    protected $fillable = [
        'reference_number',
        'member_id',
        'type', // POKOK, WAJIB, SUKARELA
        'amount',
        'status', // PENDING_VERIFIKASI, CONFIRMED, DITOLAK
        'source', // KAS_TUNAI, BANK
        'payment_method', // TRANSFER_BANK, QRIS, KAS_TUNAI
        'proof_image_url',
        'transaction_date',
        'verified_at',
        'verified_by_user_id',
        'rejection_reason',
        'notes',
        'recorded_by_user_id',
    ];

    protected $casts = [
        'amount' => 'decimal:2',
        'transaction_date' => 'date',
        'verified_at' => 'datetime',
    ];

    public function member()
    {
        return $this->belongsTo(Member::class);
    }

    public function recordedBy()
    {
        return $this->belongsTo(User::class, 'recorded_by_user_id');
    }

    public function verifiedBy()
    {
        return $this->belongsTo(User::class, 'verified_by_user_id');
    }
}
