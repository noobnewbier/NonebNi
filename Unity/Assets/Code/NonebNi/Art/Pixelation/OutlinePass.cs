using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.RenderGraphModule;
using UnityEngine.Rendering.RenderGraphModule.Util;
using UnityEngine.Rendering.Universal;

namespace NonebNi.Art.Pixelation
{
    public class OutlinePass : ScriptableRenderPass
    {
        private static readonly int BlitDepthTexture = Shader.PropertyToID("_BlitDepthTexture");
        private Material _compositeMaterial;
        private Material _outlineMaterial;

        private readonly List<ShaderTagId> _outlinePassIds = new ()
        {
            new ("Outline")
        };

        public OutlinePass(Material compositeMaterial, Material outlineMaterial)
        {
            _compositeMaterial = compositeMaterial;
            _outlineMaterial = outlineMaterial;
            
            ConfigureInput(ScriptableRenderPassInput.Depth | ScriptableRenderPassInput.Color);
        }


        // This static method is used to execute the pass and passed as the RenderFunc delegate to the RenderGraph render pass.
        private static void ExecuteMaskPass(MaskData data, RasterGraphContext context)
        {
            context.cmd.DrawRendererList(data.RendererListHandle);
        }

        private static void ExecuteOutlineCompositePass(CompositeData data, RasterGraphContext context)
        {
            data.compositeMaterial.SetTexture("_OutlineDepthTexture",data.outlineDepthTexture);
            Blitter.BlitTexture(context.cmd, data.outlineTexture, new (1, 1, 0, 0), data.compositeMaterial, 0);
        }

        // This is where the renderGraph handle can be accessed.
        // Each ScriptableRenderPass can use the RenderGraph handle to add multiple render passes to the render graph.
        public override void RecordRenderGraph(RenderGraph renderGraph, ContextContainer frameData)
        {
            // UniversalResourceData contains all the texture handles used by the renderer, including the active color and depth textures
            // The active color and depth textures are the main color and depth buffers that the camera renders into.
            var resourceData = frameData.Get<UniversalResourceData>();
            var cameraTarget = resourceData.activeColorTexture;
            if (!cameraTarget.IsValid())
            {
                Debug.LogError("Invalid camera target - what went wrong?");
                return;
            }

            // todo: - this is the base pass.
            var cameraData = frameData.Get<UniversalCameraData>();
            var universalRenderingData = frameData.Get<UniversalRenderingData>();
            var lightData = frameData.Get<UniversalLightData>();
            var desc = new TextureDesc(cameraData.cameraTargetDescriptor.width, cameraData.cameraTargetDescriptor.height)
            {
                useMipMap = false,
                filterMode = FilterMode.Point,
                clearBuffer = true
            };

            desc.name = "OutlineMask";
            desc.depthBufferBits = DepthBits.None;
            desc.colorFormat = cameraData.cameraTargetDescriptor.graphicsFormat;
            var outlineMaskTexture = renderGraph.CreateTexture(desc);

            desc.name = "OutlineDepth";
            desc.depthBufferBits = DepthBits.Depth32;
            var outlineDepthTexture = renderGraph.CreateTexture(desc);
            
            desc.name = "OutlineTexture";
            desc.depthBufferBits = DepthBits.None;
            desc.colorFormat = cameraData.cameraTargetDescriptor.graphicsFormat;
            var outlineFinalTexture = renderGraph.CreateTexture(desc);


            // Outline Mask
            using (var builder = renderGraph.AddRasterRenderPass<MaskData>("OutlineMask", out var passData))
            {
                {
                    // Fill up the passData with the data needed by the pass.
                    // Access the relevant frame data from the Universal Render Pipeline.
                    var sortFlags = cameraData.defaultOpaqueSortFlags;
                    var renderQueueRange = RenderQueueRange.opaque;
                    var filterSettings = new FilteringSettings(renderQueueRange);

                    var drawSettings = RenderingUtils.CreateDrawingSettings(_outlinePassIds, universalRenderingData, cameraData, lightData, sortFlags);

                    var param = new RendererListParams(universalRenderingData.cullResults, drawSettings, filterSettings);
                    passData.RendererListHandle = renderGraph.CreateRendererList(param);
                }

                // Optional check to make sure the rendererList is valid. If it isn't, the pass will not execute (instead of the render graph possibly throwing an error).
                if (!passData.RendererListHandle.IsValid())
                {
                    Debug.LogError("Invalid renderer list");
                    return;
                }

                // We declare the RendererList we just created as an input dependency to this pass, via UseRendererList().
                builder.UseRendererList(passData.RendererListHandle);

                builder.SetRenderAttachment(outlineMaskTexture, 0);
                builder.SetGlobalTextureAfterPass(outlineMaskTexture, Shader.PropertyToID("_OutlineMask")); //todo: nuke?

                //todo: do I need depth? Can't/should I just use what 
                builder.SetRenderAttachmentDepth(outlineDepthTexture /*, AccessFlags.WriteAll*/);
                builder.SetGlobalTextureAfterPass(outlineDepthTexture, Shader.PropertyToID("_OutlineDepth"));

                // Assign the ExecutePass function to the render pass delegate, which will be called by the render graph when executing the pass.
                builder.SetRenderFunc(static (MaskData data, RasterGraphContext context) => ExecuteMaskPass(data, context));
            }

            // Outline Detection
            {
                var blitParams = new RenderGraphUtils.BlitMaterialParameters
                (
                    outlineMaskTexture,
                    outlineFinalTexture,
                    _outlineMaterial,
                    0
                );
                renderGraph.AddBlitPass(blitParams, "OutlineDetection");
            }

            using (var builder = renderGraph.AddRasterRenderPass<CompositeData>("CompositeOutline", out var passData))
            {
                builder.UseTexture(outlineFinalTexture);
                passData.outlineTexture = outlineFinalTexture;
                builder.UseTexture(outlineDepthTexture);
                passData.outlineDepthTexture = outlineDepthTexture;
            
                passData.compositeMaterial = _compositeMaterial;
            
                builder.SetRenderAttachment(cameraTarget, 0);
                builder.SetRenderFunc(static (CompositeData data, RasterGraphContext context) => ExecuteOutlineCompositePass(data, context));
            }
        }

        private class MaskData
        {
            public RendererListHandle RendererListHandle;
        }

        private class CompositeData
        {
            public TextureHandle outlineTexture;
            public TextureHandle outlineDepthTexture;
            public Material compositeMaterial;
        }
    }
}