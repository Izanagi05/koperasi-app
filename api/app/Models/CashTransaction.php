<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class CashTransaction extends Model
{
    use HasFactory;

    protected $table = 'cash_transactions';

    protected $fillable = [
        'reference_number',
        'type', // INCOME, EXPENSE
        'category',
        'amount',
        'date',
        'description',
        'related_id',
        'recorded_by_user_id',
        'source', // KAS_TUNAI, BANK
        'recipient_or_vendor',
    ];

    protected $casts = [
        'amount' => 'decimal:2',
        'date' => 'date',
    ];

    public function recordedBy()
    {
        return $this->belongsTo(User::class, 'recorded_by_user_id');
    }
}
