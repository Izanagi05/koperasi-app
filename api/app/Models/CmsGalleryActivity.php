<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class CmsGalleryActivity extends Model
{
    use HasFactory;

    protected $table = 'cms_gallery_activities';

    protected $fillable = [
        'title',
        'category',
        'date',
        'location',
        'image_url',
        'description',
        'is_featured',
        'order_index',
        'is_active',
        'created_by_user_id',
    ];

    protected $casts = [
        'is_featured' => 'boolean',
        'is_active' => 'boolean',
        'order_index' => 'integer',
    ];

    public function createdBy()
    {
        return $this->belongsTo(User::class, 'created_by_user_id');
    }
}
