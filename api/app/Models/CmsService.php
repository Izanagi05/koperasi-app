<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class CmsService extends Model
{
    use HasFactory;

    protected $table = 'cms_services';

    protected $fillable = [
        'code',
        'tag',
        'title',
        'description',
        'points',
        'footer_note',
        'order_index',
        'is_active',
        'updated_by_user_id',
    ];

    protected $casts = [
        'points' => 'array',
        'is_active' => 'boolean',
        'order_index' => 'integer',
    ];

    public function updatedBy()
    {
        return $this->belongsTo(User::class, 'updated_by_user_id');
    }
}
