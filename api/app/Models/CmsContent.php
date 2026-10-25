<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class CmsContent extends Model
{
    use HasFactory;

    protected $table = 'cms_contents';

    protected $fillable = [
        'section_key',
        'content_payload',
        'updated_by_user_id',
    ];

    protected $casts = [
        'content_payload' => 'array',
    ];

    public function updatedBy()
    {
        return $this->belongsTo(User::class, 'updated_by_user_id');
    }
}
