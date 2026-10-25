<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class LoanInstallment extends Model
{
    use HasFactory;

    protected $table = 'loan_installments';

    protected $fillable = [
        'loan_id',
        'period_id',
        'month_number',
        'due_date',
        'amount',
        'paid_amount',
        'paid_at',
        'status',
    ];

    protected $casts = [
        'month_number' => 'integer',
        'due_date' => 'date',
        'amount' => 'decimal:2',
        'paid_amount' => 'decimal:2',
        'paid_at' => 'datetime',
    ];

    public function loan()
    {
        return $this->belongsTo(Loan::class);
    }

    public function period()
    {
        return $this->belongsTo(LoanPeriod::class, 'period_id');
    }
}
