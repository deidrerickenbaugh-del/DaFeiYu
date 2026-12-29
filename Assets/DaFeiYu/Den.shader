Shader "Prairie Nest/Haven/Blanket Fort"
{
    Properties
    {
        [NoScaleOffset] _MainTex ("Cloth and crayon atlas", 2D) = "white" {}
        [NoScaleOffset] _Nap ("Brushed cotton", 2D) = "gray" {}
        [HideInInspector] _RestA ("Whales and cushions", Vector) = (1,1,1,1)
        [HideInInspector] _RestB ("Cushions", Vector) = (1,1,1,1)
        [HideInInspector] _RestC ("Bolsters", Vector) = (1,1,0,0)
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

            #pragma vertex vert
            #pragma fragment frag
            #pragma target 3.0
            #pragma multi_compile_instancing
            #include "UnityCG.cginc"
            sampler2D _MainTex, _Nap;
            float _UdonFortShade, _UdonRoomShade;
            float _UdonDenPressA, _UdonDenPressB, _UdonDenStars;
            float4 _RestA, _RestB, _RestC;

            struct Input
            {
                float4 vertex : POSITION;
                float3 normal : NORMAL;
                half4 color : COLOR;
                float2 uv : TEXCOORD0;
                float2 surface : TEXCOORD1;
                float2 baked : TEXCOORD2;
                float4 press : TEXCOORD3;
                float4 contactA : TEXCOORD4;
                float4 contactB : TEXCOORD5;
                float4 contactC : TEXCOORD6;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };
            struct Pixel
            {
                float4 position : SV_POSITION;
                float3 world : TEXCOORD0;
                half3 normal : TEXCOORD1;
                float4 uv : TEXCOORD2;
                half4 albedo : COLOR;
                half3 shade : TEXCOORD3;
                float3 local : TEXCOORD4;
                UNITY_VERTEX_OUTPUT_STEREO
            };
            Pixel vert(Input v)
            {
                Pixel o;
                UNITY_SETUP_INSTANCE_ID(v);
                UNITY_INITIALIZE_OUTPUT(Pixel,o);
                UNITY_INITIALIZE_VERTEX_OUTPUT_STEREO(o);
                if (v.press.z > .5)
                {
                    half amount = dot(v.press.xy, float2(_UdonDenPressA, _UdonDenPressB));
                    v.vertex.y -= .041 * amount;
                    half ao = dot(v.contactA, _RestA) + dot(v.contactB, _RestB) + dot(v.contactC, _RestC);
                    v.color.a *= exp2(-1.58 * ao - .32 * amount);
                }
                o.position=UnityObjectToClipPos(v.vertex);
                o.world=mul(unity_ObjectToWorld,v.vertex).xyz;
                o.normal=UnityObjectToWorldNormal(v.normal);
                o.local=v.vertex.xyz;
                o.uv=float4(v.uv, fmod(v.surface.x,4), floor(v.surface.x*.25));
                o.albedo=v.color;
                o.shade=half3(v.baked,v.surface.y);
                return o;
            }
            // A scattering of phosphor cutouts on the underside of the tent.
            // The stars follow the folds rather than facing the camera.
            half3 stickers(float2 xz)
            {
                float2 field = xz * float2(1.53, 1.66);
                float2 tile = floor(field);
                float3 seed = frac(float3(tile.xyx) * float3(.1031,.103,.0973));
                seed += dot(seed, seed.yzx + 33.33);
                seed = frac((seed.xxy + seed.yzz) * seed.zyx);
                float2 delta = (frac(field) - .19 - .62 * seed.xy) * float2(1,.89);
                float theta = atan2(delta.y,delta.x) + seed.x * 4.78;
                float local = abs(frac(theta * .795774715 + .5) - .5) * 1.256637;
                float size = .048 + .071 * seed.y;
                float radius = length(delta) / size;
                float edge = .276 / (.276 * cos(local) + .622 * sin(local));
                half sharpness = smoothstep(-.046,.046,edge-radius);
                half shine = .75 * sharpness + .23 * exp2(-radius * radius * .69);
                half3 shade = lerp(half3(.22,.68,.59),half3(.78,.93,.38),seed.x);
                return shade * shine * smoothstep(.29,.52,seed.z) * _UdonDenStars;
            }
            half4 frag(Pixel i, fixed facing : VFACE) : SV_Target
            {
                UNITY_SETUP_STEREO_EYE_INDEX_POST_VERTEX(i);
                float2 uv=.25*i.uv.zw+(8+496*frac(i.uv.xy))/2048;
                // Derivatives of unwrapped UVs keep the seams out of the mip chain.
                half3 fabric=tex2Dgrad(_MainTex,uv,ddx(i.uv.xy)*.2421875,ddy(i.uv.xy)*.2421875).rgb;
                half3 n=normalize(i.normal)*(facing<0?-1:1);
                half3 view=normalize(_WorldSpaceCameraPos.xyz-i.world);
                half rim=1-saturate(dot(view,n));
                half level=saturate(.78-_UdonFortShade);
                float3 location=BayLocal(i.world);
                float3 q=location-float3(12.96,1.3,-4.04);
                half room=smoothstep(10.48,11.12,location.x)*(1-smoothstep(2.06,2.26,abs(q.z)))*(1-smoothstep(2.01,2.24,q.x));
                half corridor=smoothstep(7.9,8.3,location.x)*(1-smoothstep(10.32,11.2,location.x))*(1-smoothstep(.87,1.54,abs(q.z+.27)));
                half sun=exp2(-6*saturate(_UdonRoomShade));
                half openLight=lerp(sun,1,room);
                half3 tint=fabric*i.albedo.rgb;
                half material=i.shade.z;
                half orientation=saturate(.55+dot(n,half3(-.23,.34,-.15)));
                half3 warm=half3(1,.69,.425);
                half3 daylight=half3(.86,.86,.88);
                half3 outdoor=half3(.77,.695,.62)*(.65+.44*orientation);
                half3 ambient=(.143+.30*orientation)*daylight*(.20+.80*sun);
                half3 accent=warm*(.095+.28*orientation);
                float3 nearby=location-float3(12.356,.74,-5.592);
                float3 window=location-float3(13.08,1.16,-6.18);
                // Transfer the static warm and cool bakes separately. The switch
                // can dim the strings without extinguishing the sky at the window.
                half3 light=ambient+.28*i.shade.y*daylight*sun;
                light+=daylight*sun*(.2+.19*orientation)/(1+dot(window,window));
                light+=level*(accent+warm*(.42*i.shade.x+.161/(.15+dot(nearby,nearby))));
                // Cool light through the narrow crossbar and the gap between
                // the tucked curtains. Falloff reaches the far sleeping whale.
                float2 pane = float2(window.x + window.z * .31, window.y + window.z * .34);
                half spot = exp2(-dot(pane*pane,float2(1.74,3.8)));
                half mullion = .41 + .59 * smoothstep(.026,.19,abs(pane.x));
                half moonlight = (.18 + .98 * spot * mullion) * saturate(.57 + dot(n,half3(.22,.24,-.43)));
                light += (1-sun)*half3(.185,.34,.71)*moonlight;
                // Attenuate residual indoor bounce as the bedside lamp fades.
                // The window highlight and the separately drawn stars stay legible.
                half lightsOut=smoothstep(0,.78,_UdonFortShade);
                light*=1-lightsOut*(.36-.10*spot*mullion);
                light *= lerp(half3(.68,.84,1),half3(1,1,1),saturate(sun+level));
                half3 hall=half3(.22,.17,.135)+warm*(.22+.34*i.shade.x)+.08*orientation;
                half3 gain=lerp(lerp(outdoor,hall,corridor),light,room)*openLight;
                half3 col=tint*gain*lerp(1,.13+.87*level/.78,corridor);
                float2 threadUV=float2(i.local.x+.44*i.local.z,i.local.y-.69*i.local.z);
                half weave=tex2D(_Nap,threadUV*2.3).r;
                if(material>.5 && material<1.5)
                {
                    half nap = tex2D(_Nap,threadUV*.31).r;
                    col*=(.83+.34*weave)*(.84+.32*nap);
                    col+=gain*(.012+.16*rim*rim)*sqrt(max(0,tint));
                    col*=lerp(1,.85+.21*orientation,room);
                    if (location.y>1.54 && n.y<-.44 && room>.7 && _UdonDenStars>.0001)
                        col+=stickers(location.xz);
                }
                if(material>1.5 && material<2.5)
                {
                    half lamp=lerp(sun*level,level,room)*openLight;
                    col+=lerp(tint,half3(1,.72,.41),.48)*half3(1,.84,.68)*lamp*(2.4+1.6*rim);
                }
                if(material>2.5 && material<3.5)
                    col*=.935+.14*tex2D(_Nap,threadUV*float2(.3,2.5)).r;
                if(material>3.5)
                {
                    half3 r=reflect(-view,n);
                    half stripe=pow(saturate(1-abs(r.y-.29)),13);
                    half windowBand=pow(saturate(dot(r,normalize(half3(-.43,.21,-.85)))),12);
                    half glint=pow(saturate(dot(r,normalize(half3(.6,.78,.22)))),36);
                    if(material<4.5) col+=gain*(.26*stripe+.42*glint)*half3(1,.77,.44);
                    else
                    {
                        half3 sky=lerp(half3(.14,.12,.095),half3(.74,.8,.85),smoothstep(-.65,.9,r.y));
                        half3 silver=sky+stripe*.55+windowBand*.54+glint*.8;
                        half3 reflection=DecodeHDR(UNITY_SAMPLE_TEXCUBE_LOD(unity_SpecCube0,r,1.9),unity_SpecCube0_HDR);
                        col=(silver*.8+reflection*.2)*lerp(.72,1.1,rim)*openLight*lerp(1,.53+.51*level,room);
                    }
                }
                return half4(col*i.albedo.a,1);
            }
            ENDCG
        }
        UsePass "Legacy Shaders/VertexLit/SHADOWCASTER"
    }
    Fallback Off
}
