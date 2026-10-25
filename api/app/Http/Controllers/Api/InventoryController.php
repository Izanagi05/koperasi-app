<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use App\Models\InventoryItem;
use App\Models\AuditLog;

class InventoryController extends Controller
{
    public function index()
    {
        $items = InventoryItem::orderBy('id', 'desc')->get();

        return response()->json([
            'success' => true,
            'data' => $items->map(function ($i) {
                return [
                    'id' => (string) $i->id,
                    'itemCode' => $i->item_code,
                    'name' => $i->name,
                    'category' => $i->category,
                    'quantity' => (int) $i->quantity,
                    'unit' => $i->unit,
                    'condition' => $i->condition,
                    'purchasePrice' => (float) $i->purchase_price,
                    'purchaseDate' => $i->purchase_date ? $i->purchase_date->format('Y-m-d') : null,
                    'location' => $i->location,
                    'pic' => $i->pic,
                    'notes' => $i->notes,
                ];
            }),
        ]);
    }

    public function store(Request $request)
    {
        $validated = $request->validate([
            'item_code' => 'required|string|unique:inventory_items,item_code',
            'name' => 'required|string',
            'category' => 'required|string',
            'quantity' => 'required|integer|min:1',
            'unit' => 'required|string',
            'condition' => 'required|string',
            'purchase_price' => 'required|numeric|min:0',
            'purchase_date' => 'required|date',
            'location' => 'required|string',
            'pic' => 'required|string',
            'notes' => 'nullable|string',
        ]);

        $item = InventoryItem::create($validated);
        $user = $request->user();

        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'CREATE',
            'module' => 'INVENTARIS',
            'entity_id' => (string) $item->id,
            'description' => "Penambahan aset inventaris baru: {$item->name} ({$item->item_code}) oleh {$user->name}.",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Aset inventaris berhasil ditambahkan.',
            'data' => $item,
        ], 201);
    }

    public function update(Request $request, $id)
    {
        $item = InventoryItem::findOrFail($id);

        $validated = $request->validate([
            'name' => 'sometimes|required|string',
            'category' => 'sometimes|required|string',
            'quantity' => 'sometimes|required|integer|min:1',
            'unit' => 'sometimes|required|string',
            'condition' => 'sometimes|required|string',
            'purchase_price' => 'sometimes|required|numeric|min:0',
            'purchase_date' => 'sometimes|required|date',
            'location' => 'sometimes|required|string',
            'pic' => 'sometimes|required|string',
            'notes' => 'nullable|string',
        ]);

        $item->update($validated);
        $user = $request->user();

        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'UPDATE',
            'module' => 'INVENTARIS',
            'entity_id' => (string) $item->id,
            'description' => "Pembaruan aset inventaris: {$item->name} ({$item->item_code}).",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Aset inventaris berhasil diperbarui.',
            'data' => $item,
        ]);
    }

    public function destroy(Request $request, $id)
    {
        $item = InventoryItem::findOrFail($id);
        $name = $item->name;
        $code = $item->item_code;
        $item->delete();

        $user = $request->user();
        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'DELETE',
            'module' => 'INVENTARIS',
            'entity_id' => (string) $id,
            'description' => "Penghapusan aset inventaris: {$name} ({$code}).",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Aset inventaris berhasil dihapus.',
        ]);
    }
}
