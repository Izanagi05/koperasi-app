<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class CmsAboutMission extends Model
{
    use HasFactory;

    protected $table = 'cms_about_missions';

    protected $fillable = [
        'about_id',
        'mission_order',
        'num_label',
        'title',
        'description',
        'tag',
        'is_active',
    ];

    protected $casts = [
        'is_active' => 'boolean',
        'mission_order' => 'integer',
    ];

    public function about()
    {
        return $this->belongsTo(CmsAbout::class, 'about_id');
    }
}
