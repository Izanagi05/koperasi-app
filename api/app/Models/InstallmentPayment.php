<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class InstallmentPayment extends Model
{
    use HasFactory;

    protected $table = 'installment_payments';

    protected $fillable = [
        'payment_number',
        'loan_id',
        'member_id',
        'amount',
        'method', // QRIS, BANK_TRANSFER, TUNAI
        'proof_image_url',
        'status', // PENDING_VERIFIKASI, TERVERIFIKASI, DITOLAK
        'submitted_at',
        'verified_at',
        'verified_by_user_id',
        'rejection_reason',
        'notes',
    ];

    protected $casts = [
        'amount' => 'decimal:2',
        'submitted_at' => 'datetime',
        'verified_at' => 'datetime',
    ];

    public function loan()
    {
        return $this->belongsTo(Loan::class);
    }

    public function member()
    {
        return $this->belongsTo(Member::class);
    }

    public function verifiedBy()
    {
        return $this->belongsTo(User::class, 'verified_by_user_id');
    }
}
