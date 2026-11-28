package hellfirepvp.modularmachinery.common.machine;

import com.google.gson.JsonDeserializationContext;
import com.google.gson.JsonDeserializer;
import com.google.gson.JsonElement;
import com.google.gson.JsonObject;
import com.google.gson.JsonParseException;
import github.kasuminova.mmce.compat.JsonUtils;

import java.lang.reflect.Type;

public class DynamicMachinePreDeserializer implements JsonDeserializer<DynamicMachine> {
    public static String getRegistryName(JsonObject root) throws JsonParseException {
        String registryName = JsonUtils.getString(root, "registryname", "");
        if (registryName.isEmpty()) {
            registryName = JsonUtils.getString(root, "registryName", "");
            if (registryName.isEmpty()) {
                throw new JsonParseException("Invalid/Missing 'registryname' !");
            }
        }
        return registryName;
    }

    public static String getPrefix(JsonObject root) throws JsonParseException {
        String localized = JsonUtils.getString(root, "prefix", "");

        if (localized.isEmpty()) {
            throw new JsonParseException("Invalid/Missing 'prefix' !");
        }

        return localized;
    }

    public static String getLocalizedName(JsonObject root) throws JsonParseException {
        String localized = JsonUtils.getString(root, "localizedname", "");

        if (localized.isEmpty()) {
            throw new JsonParseException("Invalid/Missing 'localizedname' !");
        }

        return localized;
    }

    public static RecipeFailureActions getFailureActions(JsonObject root) throws JsonParseException {
        JsonElement failureAction = root.get("failure-action");
        if (!failureAction.isJsonPrimitive() || !failureAction.getAsJsonPrimitive().isString()) {
            throw new JsonParseException("'failure-action' has to be 'reset', 'still' or 'decrease'!");
        }
        String action = failureAction.getAsJsonPrimitive().getAsString();
        return RecipeFailureActions.getFailureAction(action);
    }

    public static boolean getRequireBlueprint(JsonObject root) throws JsonParseException {
        JsonElement elementBlueprint = root.get("requires-blueprint");
        if (!elementBlueprint.isJsonPrimitive() || !elementBlueprint.getAsJsonPrimitive().isBoolean()) {
            throw new JsonParseException("'requires-blueprint' has to be either 'true' or 'false'!");
        }
        return elementBlueprint.getAsJsonPrimitive().getAsBoolean();
    }

    public static int getColor(JsonObject root) throws JsonParseException {
        JsonElement elementColor = root.get("color");
        if (!elementColor.isJsonPrimitive()) {
            throw new JsonParseException("The Color defined in 'color' should be a hex integer number! Found " + elementColor + " instead!");
        }
        int hexColor;
        String hexStr = elementColor.getAsJsonPrimitive().getAsString();
        try {
            hexColor = Integer.parseInt(hexStr, 16);
        } catch (NumberFormatException parseExc) {
            throw new JsonParseException("The Color defined in 'color' should be a hex integer number! Found " + elementColor + " instead!", parseExc);
        }
        return hexColor;
    }

    public static boolean getHasFactory(JsonObject root) throws JsonParseException {
        return getFactoryFlag(root, "has-factory");
    }

    public static boolean getFactoryOnly(JsonObject root) throws JsonParseException {
        return getFactoryFlag(root, "factory-only");
    }

    private static boolean getFactoryFlag(JsonObject root, String key) {
        JsonElement element = root.get(key);
        if (element != null && element.isJsonPrimitive()) {
            String value = element.getAsString();
            if ("true".equalsIgnoreCase(value)) return true;
            if ("false".equalsIgnoreCase(value)) return false;
        }
        throw new JsonParseException("'" + key + "' has to be either 'true' or 'false'!");
    }

    @Override
    public DynamicMachine deserialize(JsonElement json, Type typeOfT, JsonDeserializationContext context) throws JsonParseException {
        JsonObject root = json.getAsJsonObject();

        String registryName = getRegistryName(root);
        String localized = getLocalizedName(root);

        DynamicMachine machine = new DynamicMachine(registryName);
        machine.setLocalizedName(localized);

        // Prefix
        if (root.has("prefix")) {
            machine.setPrefix(getPrefix(root));
        }

        // Failure Action
        if (root.has("failure-action")) {
            machine.setFailureAction(getFailureActions(root));
        }

        // Requires Blueprint
        if (root.has("requires-blueprint")) {
            machine.setRequiresBlueprint(getRequireBlueprint(root));
        }

        // Color
        if (root.has("color")) {
            machine.setDefinedColor(getColor(root));
        }

        // Has Factory
        if (root.has("has-factory")) {
            machine.setHasFactory(getHasFactory(root));
        }

        // Factory Only
        if (root.has("factory-only")) {
            machine.setFactoryOnly(getFactoryOnly(root));
        }

        return machine;
    }
}
