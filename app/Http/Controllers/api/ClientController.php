<?php

namespace App\Http\Controllers\api;

use App\Http\Controllers\Controller;
use App\Http\Requests\ClientStoreRequest;
use App\Http\Requests\ClientUpdateRequest;
use App\Http\Resources\ClientResource;
use App\Models\Client;
use App\Models\User;
use Auth;
use Illuminate\Http\Request;
use Ramsey\Uuid\Type\Integer;

class ClientController extends Controller
{
    public function index(Request $request)
{
    $query = Auth::user()->clients();

    if ($request->filled('search')) {
        $search = $request->search;
        $query->where(function ($q) use ($search) {
            $q->where('name', 'like', "%{$search}%")
                ->orWhere('email', 'like', "%{$search}%")
                ->orWhere('phone', 'like', "%{$search}%");
        });
    }

    return ClientResource::collection($query->simplePaginate(10));
}
    public function store(ClientStoreRequest $request)
    {
        $validated = $request->validated();
        $validated['user_id'] = Auth::id();
        $data = Client::create($validated);
        return response()->json([
            'msg' => 'client added successfully',
            'data' => new ClientResource($data)
        ], 201);
    }
    public function show($ClientId)
    {
        $data = Auth::user()->clients()->where('id', $ClientId)->firstOrFail();
        return new ClientResource($data);
    }
    public function update(ClientUpdateRequest $request, $ClientId)
    {
        /**
         * @var Client
         */
        $client = Auth::user()->clients()->where('id', $ClientId)->firstOrFail();
        $data = $client->update($request->validated());
        return response()->json([
            "msg" => "Client updated successfully",
            "client" => new ClientResource($client)
        ], 200);
    }
    public function destroy($ClientId)
    {
        /**
         * @var Client
         */
        $client = Auth::user()->clients()->where("id", $ClientId)->first();
        if (!$client) {
            return response()->json([
                "msg" => "Client not found"
            ], 404);
        }
        if ($client->invoices()->exists()) {
            return response()->json([
                "msg" => "client has invoices , delete them first"
            ], 422);
        }
        $client->delete();
        return response()->json([
            "msg" => "Client deleted successfully"
        ], 200);
    }
}
