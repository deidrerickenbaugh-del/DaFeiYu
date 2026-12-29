Shader "Prairie Nest/Fish Paint"
{
    Properties
    {
        _MainTex ("Original painted skin", 2D) = "white" {}
        _VertexPaint ("Vertex colours", Range(0,1)) = 0
        _Response ("Light response", Range(0,1)) = .78
        [HideInInspector] _CompanionLighting ("Follow room lights", Float) = 0
    }
    SubShader
    {
        Tags { "RenderType"="Opaque" "Queue"="Geometry" }
        Cull Off
        Pass
        {
            Tags { "LightMode"="ForwardBase" }
            CGPROGRAM
float3 BayLocal(float3 pos){
    float2 delta=pos.xz-float2(10.12,-4.04);
    return float3(.75470958*delta.x+.65605903*delta.y+9.62,pos.y,-.65605903*delta.x+.75470958*delta.y-4.04);
}

            #pragma target 3.0
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile_fwdbase nolightmap nodirlightmap nodynlightmap novertexlight
            #pragma multi_compile_instancing
            #include "UnityCG.cginc"
            #include "Lighting.cginc"
            #include "AutoLight.cginc"
            sampler2D _MainTex;
            half _Response, _VertexPaint, _CompanionLighting;
            float _UdonRoomShade, _UdonFortShade;
            float4 _UdonCompanionFire;

            // Low frequency bounce is evaluated on the skinned vertices. No extra
            // light pass or texture lookup. Leave shared drawing props unchanged.
            half3 CompanionLight(float3 world, half3 n)
            {
                float3 p=BayLocal(world);
                half sun=exp2(-6.0*saturate(_UdonRoomShade));
                half bay=smoothstep(9.25,10.85,p.x)*(1-smoothstep(1.91,2.45,abs(p.z+4.04)));
                if(_CompanionLighting<.5)
                    return exp2(-6.0*saturate(lerp(_UdonRoomShade,.08+_UdonFortShade*.78,bay))).xxx;
                bay*=(1-smoothstep(14.96,15.34,p.x))*(1-smoothstep(2.18,2.56,p.y));
                half3 gain=half3(sun,sun,sun);
                if(bay>.001)
                {
                    // Work in the same rotated coordinates and use the same two
                    // sources as Den.shader. Preserve detail on the unlit cheek.
                    half3 localN=half3(.75471*n.x+.65606*n.z,n.y,-.65606*n.x+.75471*n.z);
                    float3 lamp=float3(12.356,.74,-5.592)-p;
                    float3 pane=float3(13.08,1.16,-6.18)-p;
                    half lampOn=saturate(1-_UdonFortShade/.78);
                    half d2=dot(lamp,lamp);
                    half facing=saturate(.5+.5*dot(localN,lamp)*rsqrt(.018+d2));
                    half windowSide=saturate(.54+.46*dot(localN,pane)*rsqrt(.04+dot(pane,pane)));
                    half3 bounce=lerp(half3(.060,.077,.112),half3(.48,.477,.465),sun);
                    bounce+=lerp(half3(.052,.073,.115),half3(.22,.24,.26),sun)*windowSide;
                    half warmth=lampOn*(.37+(.12+.36*facing)/(1+1.14*d2))*(1-.36*sun);
                    bounce+=half3(1,.79,.60)*warmth;
                    gain=lerp(gain,bounce,bay);
                }
                // The stove only warms the side turned towards the embers.
                float3 delta=_UdonCompanionFire.xyz-world;
                float dist2=dot(delta,delta);
                if(dist2<4 && _UdonCompanionFire.w>0)
                {
                    half wrap=saturate(.42+.58*dot(n,delta)*rsqrt(.012+dist2));
                    half falloff=saturate(1-.25*dist2);
                    gain+=half3(1,.52,.23)*(_UdonCompanionFire.w*2.08)*(.17+.83*wrap)*
                          (falloff*falloff/(.62+dist2))*(1-.76*sun);
                }
                return gain;
            }
            struct Input
            {
                float4 vertex : POSITION;
                float3 normal : NORMAL;
                float2 uv : TEXCOORD0;
                half4 color : COLOR;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };
            struct Surface
            {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
                float3 world : TEXCOORD1;
                float3 normal : TEXCOORD2;
                SHADOW_COORDS(3)
                half3 roomLight : TEXCOORD4;
                half3 paint : COLOR;
                UNITY_VERTEX_OUTPUT_STEREO
            };
            Surface vert(Input v)
            {
                Surface o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_INITIALIZE_OUTPUT(Surface, o);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                o.pos = UnityObjectToClipPos(v.vertex);
                o.world = mul(unity_ObjectToWorld, v.vertex).xyz;
                o.normal = UnityObjectToWorldNormal(v.normal);
                o.roomLight = CompanionLight(o.world,o.normal);
                o.uv = v.uv;
                o.paint = lerp(half3(1,1,1), v.color.rgb, _VertexPaint);
                TRANSFER_SHADOW_WPOS(o,o.world)
                return o;
            }
            half4 frag(Surface i, half face : VFACE) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                half3 n = normalize(i.normal) * (face>0 ? 1 : -1);
                half3 lightDirection = normalize(UnityWorldSpaceLightDir(i.world));
                half3 viewDirection = normalize(UnityWorldSpaceViewDir(i.world));
                half shade = SHADOW_ATTENUATION(i);
                half wrapped = smoothstep(-.52h,.93h,dot(n,lightDirection));
                half edge = pow(1-saturate(dot(n,viewDirection)),3);
                // A few of the original facial UV islands are only several texels
                // wide. Their coarse mips contain unrelated hair and outline paint.
                float2 dx = ddx(i.uv) * 4096.0;
                float2 dy = ddy(i.uv) * 4096.0;
                float footprint = max(dot(dx,dx),dot(dy,dy));
                float level = clamp(.5 * log2(max(footprint,1.0)),0.0,1.0);
                half3 painted = tex2Dlod(_MainTex,float4(i.uv,0,level)).rgb * i.paint;
                half3 ambient = max(0,ShadeSH9(half4(n,1)));
                half3 indirect = half3(.46,.48,.54) + .42 * ambient;
                half3 sunlight = _LightColor0.rgb * shade * (.13h+.76h*wrapped);
                half3 color = painted * lerp(half3(1,1,1), indirect+sunlight, _Response);
                color += .063 * _Response * shade * edge * wrapped * _LightColor0.rgb;
                UNITY_APPLY_FOG(i.pos.z, color);
                return half4(color*i.roomLight,1);
            }
            ENDCG
        }
        Pass
        {
            Name "ShadowCaster"
            Tags { "LightMode"="ShadowCaster" }
            ZWrite On
            CGPROGRAM
float3 BayLocal(float3 pos){
    float2 delta=pos.xz-float2(10.12,-4.04);
    return float3(.75470958*delta.x+.65605903*delta.y+9.62,pos.y,-.65605903*delta.x+.75470958*delta.y-4.04);
}

            #pragma vertex vertShadow
            #pragma fragment fragShadow
            #pragma multi_compile_shadowcaster
            #pragma multi_compile_instancing
            #include "UnityCG.cginc"
            struct shadowOut { V2F_SHADOW_CASTER; UNITY_VERTEX_OUTPUT_STEREO };
            shadowOut vertShadow(appdata_base v)
            {
                shadowOut o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                TRANSFER_SHADOW_CASTER_NORMALOFFSET(o)
                return o;
            }
            float4 fragShadow(shadowOut i) : SV_Target { SHADOW_CASTER_FRAGMENT(i) }
            ENDCG
        }
    }
    Fallback "Diffuse"
}
