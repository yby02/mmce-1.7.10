package hellfirepvp.modularmachinery.client.gui;

import github.kasuminova.mmce.compat.Worlds;

import net.minecraft.util.StatCollector;

import github.kasuminova.mmce.common.event.client.ControllerGUIRenderEvent;
import hellfirepvp.modularmachinery.ModularMachinery;
import hellfirepvp.modularmachinery.client.gui.widget.GuiScrollbar;
import hellfirepvp.modularmachinery.common.container.ContainerFactoryController;
import hellfirepvp.modularmachinery.common.crafting.ActiveMachineRecipe;
import hellfirepvp.modularmachinery.common.crafting.helper.CraftingStatus;
import hellfirepvp.modularmachinery.common.machine.DynamicMachine;
import hellfirepvp.modularmachinery.common.machine.factory.FactoryRecipeThread;
import hellfirepvp.modularmachinery.common.tiles.TileFactoryController;
import hellfirepvp.modularmachinery.common.tiles.base.TileMultiblockMachineController;
import hellfirepvp.modularmachinery.common.util.MiscUtils;
import net.minecraft.client.gui.FontRenderer;
import net.minecraft.client.gui.Gui;
import github.kasuminova.mmce.compat.client.GlStateManager;
import net.minecraft.client.resources.I18n;
import net.minecraft.entity.player.EntityPlayer;
import net.minecraft.util.ResourceLocation;
import org.lwjgl.input.Mouse;

import java.util.ArrayList;
import java.util.Collection;
import java.util.List;
import java.util.Map;

public class GuiFactoryController extends GuiContainerBase<ContainerFactoryController> {
    public static final  double           FONT_SCALE                = 0.72;
    private static final ResourceLocation TEXTURES_FACTORY          = new ResourceLocation(ModularMachinery.MODID, "textures/gui/guifactory.png");
    private static final ResourceLocation TEXTURES_FACTORY_ELEMENTS = new ResourceLocation(ModularMachinery.MODID, "textures/gui/guifactoryelements.png");
    private static final int              SCROLLBAR_TOP             = 8;
    private static final int              SCROLLBAR_LEFT            = 94;
    private static final int              SCROLLBAR_HEIGHT          = 197;
    private static final int              MAX_PAGE_ELEMENTS         = 6;
    private static final int              FACTORY_ELEMENT_WIDTH     = 86;
    private static final int              FACTORY_ELEMENT_HEIGHT    = 32;
    private static final int              TEXT_DRAW_OFFSET_X        = 113;
    private static final int              TEXT_DRAW_OFFSET_Y        = 12;
    // Inner right and bottom margins of the status panel in guifactory.png, in GUI pixels.
    private static final int              STATUS_TEXT_RIGHT         = 246;
    private static final int              STATUS_TEXT_BOTTOM        = 122;
    private static final int              RECIPE_QUEUE_OFFSET_X     = 8;
    private static final int              RECIPE_QUEUE_OFFSET_Y     = 8;

    private final GuiScrollbar          scrollbar = new GuiScrollbar();
    private final TileFactoryController factory;

    public GuiFactoryController(TileFactoryController factory, EntityPlayer player) {
        super(new ContainerFactoryController(factory, player));
        this.factory = factory;
        this.xSize = 280;
        this.ySize = 213;
    }

    /** Draw a paragraph and return the next line's Y in scaled font coordinates. */
    private int drawStatusText(int y, String text) {
        int x = (int) (TEXT_DRAW_OFFSET_X / FONT_SCALE);
        int width = (int) ((STATUS_TEXT_RIGHT - TEXT_DRAW_OFFSET_X) / FONT_SCALE);
        int bottom = (int) (STATUS_TEXT_BOTTOM / FONT_SCALE);
        FontRenderer fr = fontRendererObj;
        List<String> lines = fr.listFormattedStringToWidth(text, width);
        for (String line : lines) {
            if (y + fr.FONT_HEIGHT + 1 > bottom) break;
            fr.drawStringWithShadow(line, x, y, 0xFFFFFF);
            y += fr.FONT_HEIGHT + 1;
        }
        return y;
    }

    private int drawBlueprintInfo(int y, DynamicMachine machine, boolean formed) {
        if (machine != null) {
            y = drawStatusText(y, I18n.format("gui.controller.blueprint", ""));
            return drawStatusText(y, machine.getLocalizedName()) + 5;
        } else if (!formed) {
            return drawStatusText(y, I18n.format("gui.controller.blueprint", I18n.format("gui.controller.blueprint.none"))) + 5;
        }
        return y;
    }

    @Override
    protected void drawGuiContainerForegroundLayer(int mouseX, int mouseY) {
        drawRecipeQueue();
        drawFactoryStatus();
    }

    @Override
    protected void drawGuiContainerBackgroundLayer(float partialTicks, int mouseX, int mouseY) {
        GlStateManager.color(1.0F, 1.0F, 1.0F, 1.0F);
        this.mc.getTextureManager().bindTexture(TEXTURES_FACTORY);
        final int x = (this.width - this.xSize) / 2;
        final int y = (this.height - this.ySize) / 2;
        Gui.func_146110_a(x, y, 0, 0, this.xSize, this.ySize, this.xSize, this.ySize);

        updateScrollbar(x, y);
        scrollbar.draw(this, mc);
    }

    private void drawRecipeQueue() {
        int offsetY = RECIPE_QUEUE_OFFSET_Y;
        int currentScroll = scrollbar.getCurrentScroll();

        Collection<FactoryRecipeThread> coreThreadList = factory.getCoreRecipeThreads().values();
        List<FactoryRecipeThread> threads = factory.getFactoryRecipeThreadList();
        List<FactoryRecipeThread> recipeThreadList = new ArrayList<>((int) ((coreThreadList.size() + threads.size()) * 1.5));
        recipeThreadList.addAll(coreThreadList);
        recipeThreadList.addAll(threads);

        for (int i = 0; i < Math.min(MAX_PAGE_ELEMENTS, recipeThreadList.size()); i++) {
            FactoryRecipeThread thread = recipeThreadList.get(i + currentScroll);
            drawRecipeInfo(thread, i + currentScroll, offsetY);
            offsetY += FACTORY_ELEMENT_HEIGHT + 1;
        }
    }

    private void drawRecipeInfo(FactoryRecipeThread thread, int id, int offsetY) {
        CraftingStatus status = thread.getStatus();
        ActiveMachineRecipe activeRecipe = thread.getActiveRecipe();

        this.mc.getTextureManager().bindTexture(TEXTURES_FACTORY_ELEMENTS);

        // Core Thread Color
        if (thread.isCoreThread()) {
            GlStateManager.color(0.7F, 0.9F, 1.0F, 1.0F);
        } else {
            GlStateManager.color(1.0F, 1.0F, 1.0F, 1.0F);
        }
        drawTexturedModalRect(RECIPE_QUEUE_OFFSET_X, offsetY, 0, 0, FACTORY_ELEMENT_WIDTH, FACTORY_ELEMENT_HEIGHT);

        // Thread Status Color
        if (status.isCrafting()) {
            GlStateManager.color(0.6F, 1.0F, 0.75F, 1.0F);
        } else {
            GlStateManager.color(1.0F, 0.6F, 0.6F, 1.0F);
        }

        if (activeRecipe != null) {
            float progress = (float) activeRecipe.getTick() / activeRecipe.getTotalTick();
            drawTexturedModalRect(RECIPE_QUEUE_OFFSET_X, offsetY, 0, 0, (int) (FACTORY_ELEMENT_WIDTH * progress), FACTORY_ELEMENT_HEIGHT);
        }

        // Text Status
        drawRecipeStatus(thread, id, offsetY + 2);
    }

    private void drawRecipeStatus(FactoryRecipeThread thread, int id, int y) {
        GlStateManager.pushMatrix();
        GlStateManager.color(1.0F, 1.0F, 1.0F, 1.0F);
        GlStateManager.scale(FONT_SCALE, FONT_SCALE, FONT_SCALE);

        FontRenderer fr = this.fontRendererObj;
        int offsetX = (int) (RECIPE_QUEUE_OFFSET_X / FONT_SCALE) + 2;
        int offsetY = (int) (y / FONT_SCALE);

        ActiveMachineRecipe activeRecipe = thread.getActiveRecipe();
        CraftingStatus status = thread.getStatus();
        int parallelism = activeRecipe == null ? 1 : activeRecipe.getParallelism();

        String threadName;
        if (thread.isCoreThread()) {
            String name = thread.getThreadName();
            threadName = StatCollector.canTranslate(name) ? I18n.format(name) : name;
        } else {
            threadName = I18n.format("gui.factory.thread", id);
        }

        if (parallelism > 1) {
            // Example: Thread #0 (Parallelism: 9)
            fr.drawString(threadName +
                    " (" + I18n.format("gui.controller.parallelism", parallelism) + ')',
                offsetX, offsetY, 0x222222);
        } else {
            fr.drawString(threadName,
                offsetX, offsetY, 0x222222);
        }
        offsetY += 12;

        List<String> out = fr.listFormattedStringToWidth(I18n.format(status.getUnlocMessage()), (int) ((FACTORY_ELEMENT_WIDTH - 6) / FONT_SCALE));
        for (String draw : out) {
            fr.drawString(draw, offsetX, offsetY, 0x222222);
            offsetY += 10;
        }

        if (activeRecipe != null && activeRecipe.getTotalTick() > 0) {
            int progress = (activeRecipe.getTick() * 100) / activeRecipe.getTotalTick();
            fr.drawString(I18n.format("gui.controller.status.crafting.progress",
                    progress + "%"),
                offsetX, offsetY, 0x222222);
        }

        GlStateManager.popMatrix();
    }

    private void drawFactoryStatus() {
        GlStateManager.pushMatrix();
        GlStateManager.scale(FONT_SCALE, FONT_SCALE, FONT_SCALE);
        int offsetY = TEXT_DRAW_OFFSET_Y;

        GlStateManager.color(1.0F, 1.0F, 1.0F, 1.0F);

        int redstone = Worlds.getStrongPower(factory.getWorld(), factory.getPos());
        if (redstone > 0) {
            drawStatusText(offsetY, I18n.format("gui.controller.status.redstone_stopped"));

            GlStateManager.color(1.0F, 1.0F, 1.0F, 1.0F);
            GlStateManager.popMatrix();
            return;
        }

        DynamicMachine machine = factory.getBlueprintMachine();
        offsetY = drawBlueprintInfo(offsetY, machine, factory.isStructureFormed());

        DynamicMachine found = factory.getFoundMachine();
        offsetY = drawStructureInfo(offsetY, found);

        if (!factory.isStructureFormed()) {
            GlStateManager.color(1.0F, 1.0F, 1.0F, 1.0F);
            GlStateManager.popMatrix();
            return;
        }
        offsetY += 5;

        offsetY = drawFactoryRecipeSearchStatusInfo(offsetY);

        int tmp = offsetY;
        offsetY = drawFactoryThreadsInfo(offsetY);
        offsetY = drawParallelismInfo(offsetY);
        if (tmp != offsetY) {
            offsetY += 5;
        }

        int usedTimeCache = TileMultiblockMachineController.usedTimeCache;
        float searchUsedTimeCache = TileMultiblockMachineController.searchUsedTimeCache;
        String workMode = TileMultiblockMachineController.workModeCache.getDisplayName();
        drawStatusText(offsetY, String.format("Avg: %sμs/t (Search: %sms), WorkMode: %s",
            usedTimeCache, MiscUtils.formatFloat(searchUsedTimeCache / 1000F, 2), workMode));

        GlStateManager.color(1.0F, 1.0F, 1.0F, 1.0F);
        GlStateManager.popMatrix();
    }

    private int drawFactoryRecipeSearchStatusInfo(int y) {
        if (!factory.hasIdleThread()) {
            return y;
        }
        y = drawStatusText(y, I18n.format("gui.controller.status"));
        String statusKey = factory.getControllerStatus().getUnlocMessage();
        return drawStatusText(y, I18n.format(statusKey)) + 5;
    }

    private int drawFactoryThreadsInfo(int y) {
        if (factory.getMaxThreads() <= 0) {
            return y;
        }
        return drawStatusText(y, I18n.format("gui.factory.threads",
            factory.getFactoryRecipeThreadList().size(), factory.getMaxThreads()));
    }

    private int drawParallelismInfo(int y) {
        int parallelism = 1;
        int maxParallelism = factory.getTotalParallelism();
        if (maxParallelism <= 1) {
            return y;
        }

        for (FactoryRecipeThread thread : factory.getFactoryRecipeThreadList()) {
            ActiveMachineRecipe activeRecipe = thread.getActiveRecipe();
            if (activeRecipe != null) {
                parallelism += (activeRecipe.getParallelism() - 1);
            }
        }
        for (final FactoryRecipeThread thread : factory.getCoreRecipeThreads().values()) {
            ActiveMachineRecipe activeRecipe = thread.getActiveRecipe();
            if (activeRecipe != null) {
                parallelism += (activeRecipe.getParallelism() - 1);
            }
        }

        if (parallelism <= 1) {
            return y;
        }

        y = drawStatusText(y, I18n.format("gui.controller.parallelism", parallelism));
        return drawStatusText(y, I18n.format("gui.controller.max_parallelism", maxParallelism));
    }

    private int drawStructureInfo(int y, DynamicMachine found) {
        if (found == null) {
            return drawStatusText(y, I18n.format("gui.controller.structure", I18n.format("gui.controller.structure.none")));
        }
        y = drawStatusText(y, I18n.format("gui.controller.structure", ""));
        y = drawStatusText(y, found.getLocalizedName());

        ControllerGUIRenderEvent event = new ControllerGUIRenderEvent(factory);
        event.postEvent();
        String[] extraInfo = event.getExtraInfo();
        if (extraInfo.length != 0) {
            y += 5;
            for (String line : extraInfo) {
                y = drawStatusText(y, line);
            }
        }
        return y;
    }

    @Override
    public void handleMouseInput() {
        super.handleMouseInput();

        final int i = Mouse.getEventDWheel();
        if (i != 0) {
            scrollbar.wheel(i);
        }
    }

    private void updateScrollbar(int displayX, int displayY) {
        scrollbar.setLeft(SCROLLBAR_LEFT + displayX).setTop(SCROLLBAR_TOP + displayY).setHeight(SCROLLBAR_HEIGHT);

        Map<String, FactoryRecipeThread> coreThreads = factory.getCoreRecipeThreads();
        List<FactoryRecipeThread> threadList = factory.getFactoryRecipeThreadList();
        scrollbar.setRange(0, Math.max(0, coreThreads.size() + threadList.size() - MAX_PAGE_ELEMENTS), 1);
    }

    @Override
    protected void mouseClicked(int mouseX, int mouseY, int mouseButton) {
        scrollbar.click(mouseX, mouseY);
        super.mouseClicked(mouseX, mouseY, mouseButton);
    }

    @Override
    protected void mouseClickMove(int mouseX, int mouseY, int clickedMouseButton, long timeSinceLastClick) {
        scrollbar.click(mouseX, mouseY);
        super.mouseClickMove(mouseX, mouseY, clickedMouseButton, timeSinceLastClick);
    }

    @Override
    protected void setWidthHeight() {
    }
}
