<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Loan extends Model
{
    use HasFactory;

    protected $table = 'loans';

    protected $fillable = [
        'loan_number',
        'member_id',
        'principal_amount',
        'tenor_months',
        'status',
        'monthly_installment',
        'remaining_balance',
        'paid_balance',
        'fund_source',
        'purpose',
        'bendahara_verified_by',
        'ketua_approved_by',
        'disbursed_by',
    ];

    protected $casts = [
        'principal_amount' => 'decimal:2',
        'monthly_installment' => 'decimal:2',
        'remaining_balance' => 'decimal:2',
        'paid_balance' => 'decimal:2',
        'tenor_months' => 'integer',
    ];

    public function member()
    {
        return $this->belongsTo(Member::class);
    }

    public function periods()
    {
        return $this->hasMany(LoanPeriod::class)->orderBy('period_number', 'asc');
    }

    public function installments()
    {
        return $this->hasMany(LoanInstallment::class)->orderBy('month_number', 'asc');
    }

    public function payments()
    {
        return $this->hasMany(InstallmentPayment::class)->orderBy('submitted_at', 'desc');
    }

    public function bendaharaVerifiedBy()
    {
        return $this->belongsTo(User::class, 'bendahara_verified_by');
    }

    public function ketuaApprovedBy()
    {
        return $this->belongsTo(User::class, 'ketua_approved_by');
    }

    public function disbursedBy()
    {
        return $this->belongsTo(User::class, 'disbursed_by');
    }
}
