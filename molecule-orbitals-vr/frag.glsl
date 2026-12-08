#define PI 3.1415926535897932384626433832795
#define SQRT_PI_INV 0.5641895835477562869480794515607725858

#define MARCH_MAX_STEP 100.0
// #define BOX_COORD_DT length(boxDim) / MARCH_MAX_STEP

uniform mat4 modelMatrix;
varying vec3 vWorldPosition;

// size of the box
uniform vec3 boxDim;
// positive and negative amplitude color
uniform vec3 posColor;
uniform vec3 negColor;

uniform float densityThreshold;
uniform float densityScaleFactor;

// which standalone real valued orbital to render
uniform int orbitalChoice;

// convert a vec3 in cartesian to spherical coordinates
// note: in the cartesian here, z is up
// in the returning vec3, x will be r, radial distance; y will be theta, azimuth angle; z will be phi, polar angle
vec3 cartToSphe(vec3 p) {
    float r = length(p);
    float t = acos(p.z / r);
    float ph = atan(p.y, p.x);
    return vec3(r, t, ph);
}

// functions for the orbitals
// all of these takes in a vector point in spherical coordinate and gives a complex
float orb_1s(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = exp(-rh);
    float Y = SQRT_PI_INV * Z_1_5;
    return R*Y;
}
float orb_2s(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = (2.0 - rh) * exp(-rh/2.0);
    float Y = 1.0/sqrt(32.0) * SQRT_PI_INV * Z_1_5;
    return R*Y;
}
float orb_2pz(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh * exp(-rh/2.0);
    float Y = 1.0/sqrt(32.0) * SQRT_PI_INV * Z_1_5 * cos(p.y);
    return R*Y;
}
float orb_2px(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh * exp(-rh/2.0);
    float Y = 1.0/sqrt(32.0) * SQRT_PI_INV * Z_1_5 * sin(p.y) * cos(p.z);
    return R*Y;
}
float orb_2py(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh * exp(-rh/2.0);
    float Y = 1.0/sqrt(32.0) * SQRT_PI_INV * Z_1_5 * sin(p.y) * sin(p.z);
    return R*Y;
}

float orb_3s(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = (27.0 - 18.0 * rh + 2.0 * rh*rh) * exp(-rh/3.0);
    float Y = 1.0/(81.0*sqrt(3.0)) * SQRT_PI_INV * Z_1_5;
    return R*Y;
}
float orb_3pz(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh * (6.0 - rh) * exp(-rh/3.0);
    float Y = sqrt(2.0)/81.0 * SQRT_PI_INV * Z_1_5 * cos(p.y);
    return R*Y;
}
float orb_3px(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh * (6.0 - rh) * exp(-rh/3.0);
    float Y = sqrt(2.0)/81.0 * SQRT_PI_INV * Z_1_5 * sin(p.y) * cos(p.z);
    return R*Y;
}
float orb_3py(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh * (6.0 - rh) * exp(-rh/3.0);
    float Y = sqrt(2.0)/81.0 * SQRT_PI_INV * Z_1_5 * sin(p.y) * sin(p.z);
    return R*Y;
}
// wave function of 3d0 aka 3dz^2 orbital (one with 2 lobes and a hula hoop)
// real value only
float orb_3dz2(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh*rh * exp(-rh/3.0);
    float cos_theta = cos(p.y);
    float Y = 1.0/(81.0*sqrt(6.0)) * SQRT_PI_INV * Z_1_5 * (3.0 * cos_theta*cos_theta - 1.0);
    return R*Y;
}
float orb_3dxz(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh*rh * exp(-rh/3.0);
    float cos_theta = cos(p.y);
    float Y = sqrt(2.0)/81.0 * SQRT_PI_INV * Z_1_5 * sin(p.y) * cos(p.y) * cos(p.z);
    return R*Y;
}
float orb_3dyz(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh*rh * exp(-rh/3.0);
    float cos_theta = cos(p.y);
    float Y = sqrt(2.0)/81.0 * SQRT_PI_INV * Z_1_5 * sin(p.y) * cos(p.y) * sin(p.z);
    return R*Y;
}
float orb_3dx2y2(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh*rh * exp(-rh/3.0);
    float cos_theta = cos(p.y);
    float sin_theta = sin(p.y);
    float Y = 1.0/(81.0*sqrt(2.0)) * SQRT_PI_INV * Z_1_5 * sin_theta * sin_theta * cos(2.0 * p.z);
    return R*Y;
}
float orb_3dxy(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh*rh * exp(-rh/3.0);
    float cos_theta = cos(p.y);
    float sin_theta = sin(p.y);
    float Y = 1.0/(81.0*sqrt(2.0)) * SQRT_PI_INV * Z_1_5 * sin_theta * sin_theta * sin(2.0 * p.z);
    return R*Y;
}
float orb_4s(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = (24.0 - 18.0*rh + 3.0*rh*rh - 0.125*rh*rh*rh) * exp(-rh/4.0);
    float Y = 1.0/(96.0 * 2.0) * SQRT_PI_INV * Z_1_5;
    return R*Y;
}
float orb_4pz(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh * (20.0 - 5.0*rh + 0.25*rh*rh) * exp(-rh/4.0);
    float Y = 1.0/(64.0 * sqrt(15.0)) * sqrt(0.75) * SQRT_PI_INV * Z_1_5 * cos(p.y);
    return R*Y;
}
float orb_4px(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh * (20.0 - 5.0*rh + 0.25*rh*rh) * exp(-rh/4.0);
    float Y = 1.0/(64.0 * sqrt(15.0)) * sqrt(0.75) * SQRT_PI_INV * Z_1_5 * sin(p.y) * cos(p.z);
    return R*Y;
}
float orb_4py(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh * (20.0 - 5.0*rh + 0.25*rh*rh) * exp(-rh/4.0);
    float Y = 1.0/(64.0 * sqrt(15.0)) * sqrt(0.75) * SQRT_PI_INV * Z_1_5 * sin(p.y) * sin(p.z);
    return R*Y;
}
float orb_4dz2(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh*rh * (6.0 - 0.5*rh) * exp(-rh/4.0);
    float cos_theta = cos(p.y);
    float Y = 1.0/(384.0*sqrt(5.0)) * sqrt(5.0/16.0) * SQRT_PI_INV * Z_1_5 * (3.0 * cos_theta*cos_theta - 1.0);
    return R*Y;
}
float orb_4dxz(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh*rh * (6.0 - 0.5*rh) * exp(-rh/4.0);
    float cos_theta = cos(p.y);
    float Y = 1.0/(384.0*sqrt(5.0)) * sqrt(15.0/4.0) * SQRT_PI_INV * Z_1_5 * sin(p.y) * cos(p.y) * cos(p.z);
    return R*Y;
}
float orb_4dyz(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh*rh * (6.0 - 0.5*rh) * exp(-rh/4.0);
    float cos_theta = cos(p.y);
    float Y = 1.0/(384.0*sqrt(5.0)) * sqrt(15.0/4.0) * SQRT_PI_INV * Z_1_5 * sin(p.y) * cos(p.y) * sin(p.z);
    return R*Y;
}
float orb_4dx2y2(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh*rh * (6.0 - 0.5*rh) * exp(-rh/4.0);
    float cos_theta = cos(p.y);
    float sin_theta = sin(p.y);
    float Y = 1.0/(384.0*sqrt(5.0)) * sqrt(15.0/16.0) * SQRT_PI_INV * Z_1_5 * sin_theta * sin_theta * cos(2.0 * p.z);
    return R*Y;
}
float orb_4dxy(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh*rh * (6.0 - 0.5*rh) * exp(-rh/4.0);
    float cos_theta = cos(p.y);
    float sin_theta = sin(p.y);
    float Y = 1.0/(384.0*sqrt(5.0)) * sqrt(15.0/16.0) * SQRT_PI_INV * Z_1_5 * sin_theta * sin_theta * sin(2.0 * p.z);
    return R*Y;
}
float orb_4fz3(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh*rh*rh * exp(-rh/4.0);
    float cos_theta = cos(p.y);
    float Y = 1.0/(768.0*sqrt(35.0)) * sqrt(7.0/16.0) * SQRT_PI_INV * Z_1_5 * (5.0 * cos_theta*cos_theta - 3.0) * cos_theta;
    return R*Y;
}
float orb_4fxz2(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh*rh*rh * exp(-rh/4.0);
    float cos_theta = cos(p.y);
    float sin_theta = sin(p.y);
    float Y = 1.0/(768.0*sqrt(35.0)) * sqrt(21.0/32.0) * SQRT_PI_INV * Z_1_5 * sin_theta * (5.0 * cos_theta*cos_theta - 1.0) * cos(p.z);
    return R*Y;
}
float orb_4fyz2(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh*rh*rh * exp(-rh/4.0);
    float cos_theta = cos(p.y);
    float sin_theta = sin(p.y);
    float Y = 1.0/(768.0*sqrt(35.0)) * sqrt(21.0/32.0) * SQRT_PI_INV * Z_1_5 * sin_theta * (5.0 * cos_theta*cos_theta - 1.0) * sin(p.z);
    return R*Y;
}
float orb_4fzx2y2(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh*rh*rh * exp(-rh/4.0);
    float cos_theta = cos(p.y);
    float sin_theta = sin(p.y);
    float Y = 1.0/(768.0*sqrt(35.0)) * sqrt(105.0/16.0) * SQRT_PI_INV * Z_1_5 * sin_theta*sin_theta * cos_theta * cos(2.0 * p.z);
    return R*Y;
}
float orb_4fxyz(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh*rh*rh * exp(-rh/4.0);
    float cos_theta = cos(p.y);
    float sin_theta = sin(p.y);
    float Y = 1.0/(768.0*sqrt(35.0)) * sqrt(105.0/16.0) * SQRT_PI_INV * Z_1_5 * sin_theta*sin_theta * cos_theta * sin(2.0 * p.z);
    return R*Y;
}
float orb_4fxx23y2(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh*rh*rh * exp(-rh/4.0);
    float cos_theta = cos(p.y);
    float sin_theta = sin(p.y);
    float Y = 1.0/(768.0*sqrt(35.0)) * sqrt(35.0/32.0) * SQRT_PI_INV * Z_1_5 * sin_theta*sin_theta*sin_theta * cos(3.0 * p.z);
    return R*Y;
}
float orb_4fy3x2y2(vec3 p, float Z) {
    float rh = Z * p.x;
    float Z_1_5 = Z * sqrt(Z);
    float R = rh*rh*rh * exp(-rh/4.0);
    float cos_theta = cos(p.y);
    float sin_theta = sin(p.y);
    float Y = 1.0/(768.0*sqrt(35.0)) * sqrt(35.0/32.0) * SQRT_PI_INV * Z_1_5 * sin_theta*sin_theta*sin_theta * sin(3.0 * p.z);
    return R*Y;
}

// evaluate an overall wavefunction at a point
float getWaveFunction(vec3 p) {
    vec3 p_sp = cartToSphe(p);
    float Z = 10.0;

    switch (orbitalChoice) {
        case 0:  return orb_1s(p_sp, Z);

        case 1:  return orb_2s(p_sp, Z);
        case 2:  return orb_2pz(p_sp, Z);
        case 3:  return orb_2px(p_sp, Z);
        case 4:  return orb_2py(p_sp, Z);

        case 5:  return orb_3s(p_sp, Z);
        case 6:  return orb_3pz(p_sp, Z);
        case 7:  return orb_3px(p_sp, Z);
        case 8:  return orb_3py(p_sp, Z);
        case 9:  return orb_3dz2(p_sp, Z);
        case 10: return orb_3dxz(p_sp, Z);
        case 11: return orb_3dyz(p_sp, Z);
        case 12: return orb_3dx2y2(p_sp, Z);
        case 13: return orb_3dxy(p_sp, Z);

        case 14: return orb_4s(p_sp, Z);
        case 15: return orb_4pz(p_sp, Z);
        case 16: return orb_4px(p_sp, Z);
        case 17: return orb_4py(p_sp, Z);
        case 18: return orb_4dz2(p_sp, Z);
        case 19: return orb_4dxz(p_sp, Z);
        case 20: return orb_4dyz(p_sp, Z);
        case 21: return orb_4dx2y2(p_sp, Z);
        case 22: return orb_4dxy(p_sp, Z);
        case 23: return orb_4fz3(p_sp, Z);
        case 24: return orb_4fxz2(p_sp, Z);
        case 25: return orb_4fyz2(p_sp, Z);
        case 26: return orb_4fzx2y2(p_sp, Z);
        case 27: return orb_4fxyz(p_sp, Z);
        case 28: return orb_4fxx23y2(p_sp, Z);
        case 29: return orb_4fy3x2y2(p_sp, Z);

        default: return 0.0;
    }

    return 0.0;
}

void main() {
    vec3 worldRayDir = normalize(vWorldPosition - cameraPosition);
    
    // Transform ray origin and direction into the box's local space
    mat4 inverseModel = inverse(modelMatrix);
    vec3 local_ro = (inverseModel * vec4(cameraPosition, 1.0)).xyz;
    vec3 local_rd = normalize((inverseModel * vec4(worldRayDir, 0.0)).xyz);

    // the local boundaries of the A-Frame box
    vec3 boxMin = boxDim * -0.5;
    vec3 boxMax = boxDim * 0.5;

    // calculate inverse ray direction to prevent division by zero issues
    vec3 invRd = 1.0 / local_rd;

    // find intersections with the X, Y, and Z planes
    vec3 t0 = (boxMin - local_ro) * invRd;
    vec3 t1 = (boxMax - local_ro) * invRd;
    vec3 tmin = min(t0, t1);
    vec3 tmax = max(t0, t1);

    // find the largest entry distance (tNear) and smallest exit distance (tFar)
    float tNear = max(max(tmin.x, tmin.y), tmin.z);
    float tFar = min(min(tmax.x, tmax.y), tmax.z);

    if (tNear > tFar || tFar < 0.0) {
        // out of bounds, discard the pixel
        gl_FragColor = vec4(0.0);
    } else {
        // resulting color of this pixel
        vec3 acc_color = vec3(0.0);
        float transmittance = 1.0;
        // float densityTotal = 0.0;
        float dt = length(boxDim) / MARCH_MAX_STEP;   // Step size (smaller = better quality, slower render)

        float tStart = max(0.0, tNear);

        // raymarching loop
        for(int i = 0; i <= 180; i++) {
            // ray length from local_ro
            float t = tStart + dt * float(i);
            // Calculate current position in 3D space
            vec3 p = local_ro + local_rd * t;
        
            // (real valued) wave function amplitude and calculate probability density
            float psi = getWaveFunction(p);
            float density = psi * psi;

            // Accumulate density if it's significant
            if (density > densityThreshold) {
                // Multiply by step size for numerical integration over the volume
                // densityTotal += density * dt;

                vec3 phase = vec3(0.0);
                if (psi > 0.0) {
                    phase = posColor;
                }
                else {
                    phase = negColor;
                }

                float step_alpha = 1.0 - exp(-density * dt * densityScaleFactor);
                acc_color += phase * step_alpha * transmittance;
                transmittance *= (1.0 - step_alpha);
            }

            // early exit if the color quota is filled or  ray has passed the area of interest
            if (t > tFar || transmittance < 0.002) {
                // color = vec3(0.0, 1.0, 0.0);
                break;
            }
        }

        // float bright = dot(color, vec3(0.299, 0.587, 0.114)) * 3.0;
        float total_alpha = 1.0 - transmittance;
        // If we don't divide the alpha back out, the edges will still look slightly dark.
        if (total_alpha > 0.001) {
            acc_color /= total_alpha;
        }

        gl_FragColor = vec4(acc_color, total_alpha);
    }
}