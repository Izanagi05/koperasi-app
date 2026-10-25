<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class CmsContactInfo extends Model
{
    use HasFactory;

    protected $table = 'cms_contact_info';

    protected $fillable = [
        'address',
        'phone',
        'whatsapp',
        'email',
        'operating_hours',
        'google_maps_url',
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
