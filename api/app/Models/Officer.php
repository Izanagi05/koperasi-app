<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Officer extends Model
{
    use HasFactory;

    protected $table = 'officers';

    protected $fillable = [
        'user_id',
        'member_id',
        'position_title',
        'role',
        'role_tag',
        'duty',
        'sk_number',
        'term_start_year',
        'term_end_year',
        'badge_color',
        'avatar_url',
        'display_order',
        'is_public_displayed',
        'status',
        'appointed_by_user_id',
        'appointed_at',
        'notes',
    ];

    protected $casts = [
        'is_public_displayed' => 'boolean',
        'display_order' => 'integer',
        'term_start_year' => 'integer',
        'term_end_year' => 'integer',
        'appointed_at' => 'date',
    ];

    public function user()
    {
        return $this->belongsTo(User::class);
    }

    public function member()
    {
        return $this->belongsTo(Member::class);
    }

    public function appointedBy()
    {
        return $this->belongsTo(User::class, 'appointed_by_user_id');
    }
}
