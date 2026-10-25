<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class CmsBranding extends Model
{
    use HasFactory;

    protected $table = 'cms_branding';

    protected $fillable = [
        'logo_url',
        'site_title',
        'tagline',
        'favicon_url',
        'updated_by_user_id',
    ];

    public function updatedBy()
    {
        return $this->belongsTo(User::class, 'updated_by_user_id');
    }
}
