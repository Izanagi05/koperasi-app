<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class LoanPeriod extends Model
{
    use HasFactory;

    protected $table = 'loan_periods';

    protected $fillable = [
        'loan_id',
        'period_number',
        'start_date',
        'end_date',
        'admin_fee_amount',
        'admin_fee_paid',
        'admin_fee_paid_at',
        'status',
        'notes',
    ];

    protected $casts = [
        'period_number' => 'integer',
        'start_date' => 'date',
        'end_date' => 'date',
        'admin_fee_amount' => 'decimal:2',
        'admin_fee_paid' => 'boolean',
        'admin_fee_paid_at' => 'datetime',
    ];

    public function loan()
    {
        return $this->belongsTo(Loan::class);
    }

    public function installments()
    {
        return $this->hasMany(LoanInstallment::class, 'period_id');
    }
}
