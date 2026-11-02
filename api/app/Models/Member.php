<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Member extends Model
{
    use HasFactory;

    protected $table = 'members';

    protected $fillable = [
        'user_id',
        'member_number',
        'full_name',
        'nik',
        'email',
        'phone',
        'address',
        'occupation',
        'birth_date',
        'birth_place',
        'gender',
        'ktp_image_url',
        'status',
        'registration_date',
        'verified_at',
        'verified_by_user_id',
        'activated_at',
        'simpanan_pokok_paid',
        'simpanan_pokok_paid_at',
        'simpanan_pokok_receipt_number',
        'simpanan_pokok_paid_amount',
        'simpanan_pokok_status',
        'is_loan_feature_unlocked',
        'is_legacy_member',
    ];

    protected $casts = [
        'birth_date' => 'date',
        'registration_date' => 'date',
        'verified_at' => 'datetime',
        'activated_at' => 'datetime',
        'simpanan_pokok_paid' => 'boolean',
        'simpanan_pokok_paid_at' => 'datetime',
        'simpanan_pokok_paid_amount' => 'decimal:2',
        'is_loan_feature_unlocked' => 'boolean',
        'is_legacy_member' => 'boolean',
    ];

    public function user()
    {
        return $this->belongsTo(User::class);
    }
}
