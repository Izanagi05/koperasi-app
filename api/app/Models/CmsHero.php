<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class CmsHero extends Model
{
    use HasFactory;

    protected $table = 'cms_hero';

    protected $fillable = [
        'badge',
        'title_line1',
        'title_highlight',
        'title_line2',
        'description',
        'cta_text',
        'image_url',
        'member_count_badge',
        'tagline_badge',
        'is_active',
        'updated_by_user_id',
    ];

    protected $casts = [
        'is_active' => 'boolean',
    ];

    public function updatedBy()
    {
        return $this->belongsTo(User::class, 'updated_by_user_id');
    }
}
