<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use App\Models\AuditLog;

class AuditLogController extends Controller
{
    /**
     * Catatan Jejak Audit Sistem
     */
    public function index(Request $request)
    {
        $query = AuditLog::query();

        if ($request->has('module') && $request->module !== 'ALL') {
            $query->where('module', $request->module);
        }

        if ($request->has('action') && $request->action !== 'ALL') {
            $query->where('action', $request->action);
        }

        $logs = $query->orderBy('created_at', 'desc')->take(200)->get();

        return response()->json([
            'success' => true,
            'data' => $logs->map(function ($l) {
                return [
                    'id' => (string) $l->id,
                    'timestamp' => $l->created_at ? $l->created_at->format('Y-m-d H:i:s') : null,
                    'userId' => (string) $l->user_id,
                    'userName' => $l->user_name,
                    'userRole' => $l->user_role,
                    'action' => $l->action,
                    'module' => $l->module,
                    'targetId' => $l->entity_id,
                    'description' => $l->description,
                    'ipAddress' => $l->ip_address,
                ];
            }),
        ]);
    }
}
