<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class CmsAbout extends Model
{
    use HasFactory;

    protected $table = 'cms_about';

    protected $fillable = [
        'badge',
        'headline',
        'description',
        'image_url',
        'image_caption',
        'legal_number',
        'legal_date',
        'jurisdiction',
        'foundation_principle',
        'vision',
        'is_active',
        'updated_by_user_id',
    ];

    protected $casts = [
        'is_active' => 'boolean',
    ];

    public function missions()
    {
        return $this->hasMany(CmsAboutMission::class, 'about_id')->orderBy('mission_order', 'asc');
    }

    public function updatedBy()
    {
        return $this->belongsTo(User::class, 'updated_by_user_id');
    }
}
