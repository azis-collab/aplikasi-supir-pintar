package com.example.aplikasi_supir

import retrofit2.Response
import retrofit2.http.Body
import retrofit2.http.POST

interface ApiService {
    @POST("/api/v1/locations")
    suspend fun sendLocation(@Body location: LocationRequest): Response<Unit>
}