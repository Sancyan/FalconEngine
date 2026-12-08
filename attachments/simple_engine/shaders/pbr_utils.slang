/* Copyright (c) 2025 Holochip Corporation
 *
 * SPDX-License-Identifier: Apache-2.0
 *
 * Licensed under the Apache License, Version 2.0 the "License";
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */
// PBR utility functions for physically-based rendering
// Shared between rasterization and ray query shaders

import common_types;

// GGX/Trowbridge-Reitz normal distribution function
// Describes the distribution of microfacet normals
//D - Distribution Term D(H)
float DistributionGGX(float NdotH, float roughness) {
    float a = roughness * roughness;
    float a2 = a * a;
    float NdotH2 = NdotH * NdotH;
    float nom = a2;
    float denom = (NdotH2 * (a2 - 1.0) + 1.0);
    denom = PI * denom * denom;
    return nom / max(denom, 0.000001);
}

// Smith's geometry function with Schlick-GGX approximation
// Describes the self-shadowing of microfacets
//G - Geometric attenuation term G(L,V,H)
float GeometrySmith(float NdotV, float NdotL, float roughness) {
    float r = roughness + 1.0;
    float k = (r * r) / 8.0;
    float ggx1 = NdotV / (NdotV * (1.0 - k) + k);
    float ggx2 = NdotL / (NdotL * (1.0 - k) + k);
    return ggx1 * ggx2;
}

// Fresnel-Schlick approximation
// Describes the ratio of reflected vs refracted light
float3 FresnelSchlick(float cosTheta, float3 F0) {
    return F0 + (1.0 - F0) * pow(saturate(1.0 - cosTheta), 5.0);
}

float FresnelSchlickDielectric(float cosTheta, float F0) {
    return F0 + (1.0 - F0) * pow(saturate(1.0 - cosTheta), 5.0);
}

float luminance(float3 linearRGB)
{
    return dot(linearRGB, float3(0.2126, 0.7152, 0.0722));
}

// F(L,H) - Fresnel Term
//  F0 = lerp(F0dielectrics, base_color, metalness)
// F0dielectrics = about 0.04 (4% reflectivity)
float3 LagardeSchlickFresnel(float cosTheta, float F90 = 1, float3 F0)
{
    //cosTheta is the NdotV product (u)
    // To avoid overlighting issue with fresnel term, F90 can be approximated to
    //F90 = saturate(1, 60*luminance(F0));
    
    return F0 + (F90 - F0) * pow(2.0, ((-5.55473 * cosTheta - 6.983146) * cosTheta));
}

float LagardeSchlickFresnel(float cosTheta, float F90 = 1, float F0)
{
    // cosTheta is the NdotV product (u)
    //  To avoid overlighting issue with fresnel term, F90 can be approximated to
    //  float F90 = saturate(1, 60*luminance(F0));

    return F0 + (F90 - F0) * pow(2.0, ((-5.55473 * cosTheta - 6.983146) * cosTheta));
}



// Returns the diffuse term before dividing by PI
float Frostbite_DisneyDiffuse(float NdotV, float NdotL, float LdotH, float linearRoughness)
{
    float energyBias = lerp(0.0, 0.5, linearRoughness);
    float energyFactor = lerp(1.0, 1.0 / 1.51, linearRoughness);
    float fd90 = energyBias + 2.0 * LdotH * LdotH * linearRoughness;

    float lightScatter = LagardeSchlickFresnel(NdotL, fd90, 1.0);
    float viewScatter = LagardeSchlickFresnel(NdotV, fd90, 1.0);

    return lightScatter * viewScatter * energyFactor;
}

// Fresnel for dielectric materials (given IOR)
float3 Fresnel_Dielectric(float cosTheta, float ior) {
    float r0 = (1.0 - ior) / (1.0 + ior);
    float3 F0 = float3(r0 * r0);
    return F0 + (1.0 - F0) * pow(saturate(1.0 - cosTheta), 5.0);
}
